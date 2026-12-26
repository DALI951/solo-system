import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../domain/models/athlete_profile.dart';
import '../../domain/models/challenge.dart';

/// Real Firebase Auth (Google Sign-In + Email/Password) & Cloud Firestore service
/// using isolated `solo_*` collections on project `calisthenics-app-77127`.
class FirebaseSyncService {
  static const String colUsers = 'solo_users';
  static const String colPublic = 'solo_public_profiles';
  static const String colFriendReqs = 'solo_friend_requests';
  static const String colChallenges = 'solo_challenges';
  static const String colAlerts = 'solo_pr_alerts';

  // Web OAuth 2.0 Client ID from Firebase project `calisthenics-app-77127` (google-services.json client_type 3)
  static const String _webClientId =
      '706687524703-l8nboplulqotabpkcfn77p0b1tqk3d04.apps.googleusercontent.com';

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const ['email', 'profile'],
    serverClientId: _webClientId,
  );

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;
  FirebaseAuth? get _auth => isFirebaseReady ? FirebaseAuth.instance : null;
  FirebaseFirestore? get _db => isFirebaseReady ? FirebaseFirestore.instance : null;

  User? get currentUser => _auth?.currentUser;
  Stream<User?> get authChanges => _auth?.authStateChanges() ?? const Stream.empty();

  static String generateFriendCode(String uid) {
    final clean = uid.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    final suffix = clean.length >= 6 ? clean.substring(0, 6) : clean.padRight(6, 'X');
    return 'SL-$suffix';
  }

  static String deriveDefaultUsername(String displayName, String? email, String uid) {
    final baseRaw = displayName.trim().isNotEmpty && displayName.trim().toLowerCase() != 'athlete'
        ? displayName
        : ((email ?? '').split('@').first);
    var handle = AthleteProfile.sanitizeUsername(baseRaw);
    if (handle.length < 3) {
      final tail = uid.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
      handle = 'hunter_${tail.length >= 4 ? tail.substring(0, 4) : tail.padRight(4, 'x')}';
    }
    return handle;
  }

  static String generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final ms = DateTime.now().microsecondsSinceEpoch;
    final buf = StringBuffer('CH-');
    var v = ms;
    for (var i = 0; i < 6; i++) {
      buf.write(chars[v % chars.length]);
      v = (v ~/ chars.length) + (i + 7) * 131;
    }
    return buf.toString();
  }

  // ---- Authentication (Google Sign-In + Email/Password) ----
  Future<User> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) throw Exception('Firebase is not initialized on this device.');

    // Clear stale Google session picker so user can always choose their Google account cleanly
    try {
      await _googleSignIn.signOut();
    } catch (_) {}

    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) {
      throw Exception('Google sign-in was cancelled.');
    }

    final googleAuth = await googleUser.authentication;
    if (googleAuth.idToken == null && googleAuth.accessToken == null) {
      throw Exception('Google did not return an auth token. Please check Play Services and try again.');
    }

    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    final userCred = await auth.signInWithCredential(credential);
    final user = userCred.user;
    if (user == null) {
      throw Exception('Failed to complete Google sign-in.');
    }
    return user;
  }

  Future<User> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) throw Exception('Firebase is not initialized on this device.');
    final cred = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user!;
    await user.updateDisplayName(displayName.trim());
    return user;
  }

  Future<User> signIn({required String email, required String password}) async {
    final auth = _auth;
    if (auth == null) throw Exception('Firebase is not initialized on this device.');
    final cred = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return cred.user!;
  }

  Future<void> sendPasswordReset(String email) async {
    final auth = _auth;
    if (auth == null) throw Exception('Firebase is not initialized.');
    await auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth?.signOut();
  }

  // ---- Private User State & Public Performance Profile ----
  Future<void> pushUserState({
    required String uid,
    required Map<String, dynamic> fullStateMap,
    required AthleteProfile profile,
    required int streakDays,
  }) async {
    final db = _db;
    if (db == null) return;
    final code = profile.friendCode.isNotEmpty ? profile.friendCode : generateFriendCode(uid);
    final handle = profile.username.length >= 3
        ? profile.username
        : deriveDefaultUsername(profile.displayName, profile.signedInEmail, uid);

    final cleanProfile = profile.copyWith(uid: uid, friendCode: code, username: handle);
    final safeState = Map<String, dynamic>.from(fullStateMap)
      ..['uid'] = uid
      ..['friendCode'] = code
      ..['username'] = handle
      ..['profile'] = cleanProfile.toJson()
      ..['updatedAt'] = FieldValue.serverTimestamp();

    await db.collection(colUsers).doc(uid).set(safeState, SetOptions(merge: true));

    // Strictly minimal public profile (ZERO weight, height, or injuries!)
    await db.collection(colPublic).doc(uid).set({
      'uid': uid,
      'displayName': profile.displayName.trim().isEmpty ? 'Athlete' : profile.displayName.trim(),
      'username': handle,
      'friendCode': code,
      'prs': profile.prs,
      'streakDays': streakDays,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>?> pullUserState(String uid) async {
    final db = _db;
    if (db == null) return null;
    final doc = await db.collection(colUsers).doc(uid).get();
    if (!doc.exists) return null;
    return doc.data();
  }

  // ---- Friends (Live Search by @username/name/code + Add + Accept/Decline Requests) ----
  Future<List<AthleteSearchHit>> searchAthletes({
    required String myUid,
    required String query,
  }) async {
    final db = _db;
    final clean = query.trim().replaceFirst(RegExp(r'^@+'), '').toLowerCase();
    if (db == null || clean.length < 2) return [];

    final snap = await db.collection(colPublic).limit(80).get();
    final hits = <AthleteSearchHit>[];
    for (final doc in snap.docs) {
      final d = doc.data();
      final uid = d['uid'] as String? ?? doc.id;
      if (uid == myUid) continue;
      final name = d['displayName'] as String? ?? 'Athlete';
      final uname = (d['username'] as String? ?? '').toLowerCase();
      final fcode = (d['friendCode'] as String? ?? '').toUpperCase();
      final matches = uname.contains(clean) ||
          name.toLowerCase().contains(clean) ||
          fcode.toLowerCase().contains(clean);
      if (!matches) continue;
      final prs = (d['prs'] as Map<String, dynamic>? ?? {})
          .map((k, v) => MapEntry(k, (v as num).toInt()));
      hits.add(AthleteSearchHit(
        uid: uid,
        displayName: name,
        username: uname,
        friendCode: fcode,
        streakDays: (d['streakDays'] as num?)?.toInt() ?? 0,
        prs: prs,
      ));
      if (hits.length >= 12) break;
    }
    return hits;
  }

  Future<String> sendFriendRequestByUid({
    required String myUid,
    required String myName,
    required String targetUid,
  }) async {
    final db = _db;
    if (db == null) throw Exception('Sign in to add friends.');
    if (targetUid == myUid) throw Exception('You cannot add yourself!');
    final doc = await db.collection(colPublic).doc(targetUid).get();
    if (!doc.exists) throw Exception('Athlete profile not found.');
    final target = doc.data()!;
    final toName = target['displayName'] as String? ?? 'Athlete';
    return _createFriendRequestDoc(
      db: db,
      myUid: myUid,
      myName: myName,
      toUid: targetUid,
      toName: toName,
    );
  }

  Future<String> sendFriendRequestByCode({
    required String myUid,
    required String myName,
    required String targetCode,
  }) async {
    final db = _db;
    if (db == null) throw Exception('Sign in to add friends.');
    final raw = targetCode.trim();
    final normCode = raw.toUpperCase();
    final normHandle = AthleteProfile.sanitizeUsername(raw);

    QuerySnapshot<Map<String, dynamic>> q =
        await db.collection(colPublic).where('friendCode', isEqualTo: normCode).limit(1).get();
    if (q.docs.isEmpty && normHandle.length >= 3) {
      q = await db.collection(colPublic).where('username', isEqualTo: normHandle).limit(1).get();
    }
    if (q.docs.isEmpty) {
      throw Exception('No athlete found matching "$raw".');
    }
    final target = q.docs.first.data();
    final toUid = target['uid'] as String;
    final toName = target['displayName'] as String? ?? 'Athlete';
    if (toUid == myUid) {
      throw Exception('That is your own account!');
    }
    return _createFriendRequestDoc(
      db: db,
      myUid: myUid,
      myName: myName,
      toUid: toUid,
      toName: toName,
    );
  }

  Future<String> _createFriendRequestDoc({
    required FirebaseFirestore db,
    required String myUid,
    required String myName,
    required String toUid,
    required String toName,
  }) async {
    final pairId = myUid.compareTo(toUid) < 0 ? '${myUid}_$toUid' : '${toUid}_$myUid';
    final existing = await db.collection(colFriendReqs).doc(pairId).get();
    if (existing.exists) {
      final st = existing.data()?['status'];
      if (st == 'accepted') throw Exception('You are already friends with $toName.');
      // If the other user already sent us a request, accept it immediately like DayMark!
      if (st == 'pending' && existing.data()?['toUid'] == myUid) {
        await existing.reference.update({
          'status': 'accepted',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return '$toName (Accepted!)';
      }
      throw Exception('A friend request with $toName is already pending.');
    }

    await db.collection(colFriendReqs).doc(pairId).set({
      'fromUid': myUid,
      'fromName': myName,
      'toUid': toUid,
      'toName': toName,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return toName;
  }

  Future<void> respondFriendRequest(String requestId, {required bool accept}) async {
    final db = _db;
    if (db == null) return;
    if (accept) {
      await db.collection(colFriendReqs).doc(requestId).update({
        'status': 'accepted',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      await db.collection(colFriendReqs).doc(requestId).delete();
    }
  }

  Future<List<FriendEntry>> fetchFriendsAndRequests(String myUid) async {
    final db = _db;
    if (db == null) return [];

    final sent = await db.collection(colFriendReqs).where('fromUid', isEqualTo: myUid).get();
    final recv = await db.collection(colFriendReqs).where('toUid', isEqualTo: myUid).get();

    final seen = <String>{};
    final out = <FriendEntry>[];
    final allDocs = [...recv.docs, ...sent.docs];

    for (final doc in allDocs) {
      if (!seen.add(doc.id)) continue;
      final d = doc.data();
      final fromUid = d['fromUid'] as String? ?? '';
      final toUid = d['toUid'] as String? ?? '';
      final st = d['status'] as String? ?? 'pending';
      final otherUid = fromUid == myUid ? toUid : fromUid;
      final otherName = fromUid == myUid
          ? (d['toName'] as String? ?? 'Athlete')
          : (d['fromName'] as String? ?? 'Athlete');

      if (st == 'accepted') {
        Map<String, int> prs = {};
        int streak = 0;
        String code = '';
        String handle = '';
        try {
          final pub = await db.collection(colPublic).doc(otherUid).get();
          if (pub.exists) {
            final pd = pub.data()!;
            code = pd['friendCode'] as String? ?? '';
            handle = pd['username'] as String? ?? '';
            streak = (pd['streakDays'] as num?)?.toInt() ?? 0;
            prs = (pd['prs'] as Map<String, dynamic>? ?? {})
                .map((k, v) => MapEntry(k, (v as num).toInt()));
          }
        } catch (_) {}
        out.add(FriendEntry(
          requestId: doc.id,
          uid: otherUid,
          name: otherName,
          status: 'accepted',
          username: handle,
          friendCode: code,
          prs: prs,
          streakDays: streak,
        ));
      } else if (st == 'pending') {
        String handle = '';
        try {
          final pub = await db.collection(colPublic).doc(otherUid).get();
          if (pub.exists) {
            handle = pub.data()?['username'] as String? ?? '';
          }
        } catch (_) {}
        out.add(FriendEntry(
          requestId: doc.id,
          uid: otherUid,
          name: otherName,
          status: toUid == myUid ? 'incoming' : 'outgoing',
          username: handle,
        ));
      }
    }
    return out;
  }

  // ---- Real Shared Monthly / Yearly Challenges ----
  Future<FriendChallenge> createCloudChallenge({
    required String myUid,
    required AthleteProfile profile,
    required String title,
    required String exerciseKey,
    required String exerciseLabel,
    required ChallengeDuration duration,
    required ChallengeScoringMode scoringMode,
  }) async {
    final db = _db;
    final days = switch (duration) {
      ChallengeDuration.weekly => 7,
      ChallengeDuration.monthly => 30,
      ChallengeDuration.yearly => 365,
    };
    final inviteCode = generateInviteCode();
    final baseline = profile.prs[exerciseKey] ?? 10;
    final initScore = scoringMode == ChallengeScoringMode.peakPr ? baseline : 0;
    final endsAt = DateTime.now().add(Duration(days: days));

    final myPart = {
      'name': profile.displayName,
      'baseline': baseline,
      'score': initScore,
      'deltaLabel': scoringMode == ChallengeScoringMode.peakPr ? '$baseline PR' : 'Joined',
    };

    if (db == null) {
      return FriendChallenge(
        id: 'local_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        exerciseKey: exerciseKey,
        exerciseLabel: exerciseLabel,
        duration: duration,
        scoringMode: scoringMode,
        daysLeft: days,
        inviteCode: inviteCode,
        createdByUid: myUid,
        participants: [
          ChallengeParticipant(
            uid: myUid,
            name: profile.displayName,
            isMe: true,
            baseline: baseline,
            score: initScore,
            deltaLabel: myPart['deltaLabel'] as String,
          ),
        ],
      );
    }

    final ref = db.collection(colChallenges).doc();
    await ref.set({
      'title': title,
      'exerciseKey': exerciseKey,
      'exerciseLabel': exerciseLabel,
      'duration': duration.name,
      'scoringMode': scoringMode.name,
      'inviteCode': inviteCode,
      'createdBy': myUid,
      'daysLeft': days,
      'endsAt': Timestamp.fromDate(endsAt),
      'participantUids': [myUid],
      'participants': {myUid: myPart},
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return FriendChallenge(
      id: ref.id,
      title: title,
      exerciseKey: exerciseKey,
      exerciseLabel: exerciseLabel,
      duration: duration,
      scoringMode: scoringMode,
      daysLeft: days,
      inviteCode: inviteCode,
      createdByUid: myUid,
      participants: [
        ChallengeParticipant(
          uid: myUid,
          name: profile.displayName,
          isMe: true,
          baseline: baseline,
          score: initScore,
          deltaLabel: myPart['deltaLabel'] as String,
        ),
      ],
    );
  }

  Future<String> joinChallengeByCode({
    required String myUid,
    required AthleteProfile profile,
    required String inviteCode,
  }) async {
    final db = _db;
    if (db == null) throw Exception('Sign in to join friend challenges.');
    final norm = inviteCode.trim().toUpperCase();
    final q = await db.collection(colChallenges).where('inviteCode', isEqualTo: norm).limit(1).get();
    if (q.docs.isEmpty) {
      throw Exception('No challenge found with code "$norm".');
    }
    final doc = q.docs.first;
    final d = doc.data();
    final uids = (d['participantUids'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
    if (uids.contains(myUid)) {
      return d['title'] as String? ?? 'Challenge';
    }
    final exKey = d['exerciseKey'] as String? ?? 'pushup';
    final mode = d['scoringMode'] as String? ?? 'totalVolume';
    final baseline = profile.prs[exKey] ?? 10;
    final initScore = mode == 'peakPr' ? baseline : 0;

    await doc.reference.update({
      'participantUids': FieldValue.arrayUnion([myUid]),
      'participants.$myUid': {
        'name': profile.displayName,
        'baseline': baseline,
        'score': initScore,
        'deltaLabel': mode == 'peakPr' ? '$baseline PR' : 'Joined',
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return d['title'] as String? ?? 'Challenge';
  }

  Future<void> syncMyChallengeScore({
    required String challengeId,
    required String myUid,
    required ChallengeParticipant me,
  }) async {
    final db = _db;
    if (db == null || challengeId.startsWith('local_')) return;
    await db.collection(colChallenges).doc(challengeId).update({
      'participants.$myUid': {
        'name': me.name,
        'baseline': me.baseline,
        'score': me.score,
        'deltaLabel': me.deltaLabel,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<FriendChallenge>> watchMyChallenges(String myUid) {
    final db = _db;
    if (db == null) return const Stream.empty();
    return db
        .collection(colChallenges)
        .where('participantUids', arrayContains: myUid)
        .snapshots()
        .map((snap) {
      return snap.docs.map((doc) {
        final d = doc.data();
        final pMap = d['participants'] as Map<String, dynamic>? ?? {};
        final parts = pMap.entries.map((e) {
          final v = e.value as Map<String, dynamic>? ?? {};
          return ChallengeParticipant(
            uid: e.key,
            name: v['name'] as String? ?? 'Athlete',
            isMe: e.key == myUid,
            baseline: (v['baseline'] as num?)?.toInt() ?? 10,
            score: (v['score'] as num?)?.toInt() ?? 0,
            deltaLabel: v['deltaLabel'] as String? ?? '',
          );
        }).toList();
        int daysLeft = (d['daysLeft'] as num?)?.toInt() ?? 30;
        if (d['endsAt'] is Timestamp) {
          daysLeft = (d['endsAt'] as Timestamp).toDate().difference(DateTime.now()).inDays.clamp(0, 365);
        }
        return FriendChallenge(
          id: doc.id,
          title: d['title'] as String? ?? 'Challenge',
          exerciseKey: d['exerciseKey'] as String? ?? 'pushup',
          exerciseLabel: d['exerciseLabel'] as String? ?? 'Push-Ups',
          duration: ChallengeDuration.values.firstWhere(
            (e) => e.name == d['duration'],
            orElse: () => ChallengeDuration.monthly,
          ),
          scoringMode: ChallengeScoringMode.values.firstWhere(
            (e) => e.name == d['scoringMode'],
            orElse: () => ChallengeScoringMode.totalVolume,
          ),
          daysLeft: daysLeft,
          inviteCode: d['inviteCode'] as String? ?? '',
          createdByUid: d['createdBy'] as String? ?? '',
          participants: parts,
        );
      }).toList();
    });
  }

  // ---- Real PR & Overtake Alerts ----
  Future<void> broadcastPrAlert({
    required String myUid,
    required String myName,
    required List<String> friendUids,
    required String message,
    required bool isPr,
  }) async {
    final db = _db;
    if (db == null) return;
    final targets = {myUid, ...friendUids}.toList();
    await db.collection(colAlerts).add({
      'senderUid': myUid,
      'senderName': myName,
      'targetUids': targets,
      'message': message,
      'isPr': isPr,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<PrAlertItem>> watchPrAlerts(String myUid) {
    final db = _db;
    if (db == null) return const Stream.empty();
    return db
        .collection(colAlerts)
        .where('targetUids', arrayContains: myUid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((doc) {
        final d = doc.data();
        final ts = d['createdAt'] is Timestamp ? (d['createdAt'] as Timestamp).toDate() : DateTime.now();
        final diffMin = DateTime.now().difference(ts).inMinutes;
        final timeStr = diffMin < 1
            ? 'Just now'
            : (diffMin < 60
                ? '${diffMin}m ago'
                : (diffMin < 1440 ? '${diffMin ~/ 60}h ago' : '${diffMin ~/ 1440}d ago'));
        return (
          ts,
          PrAlertItem(
            id: doc.id,
            who: d['senderName'] as String? ?? 'Athlete',
            message: d['message'] as String? ?? '',
            timeLabel: timeStr,
            isPr: d['isPr'] as bool? ?? true,
          )
        );
      }).toList();
      list.sort((a, b) => b.$1.compareTo(a.$1));
      return list.map((e) => e.$2).take(20).toList();
    });
  }
}
