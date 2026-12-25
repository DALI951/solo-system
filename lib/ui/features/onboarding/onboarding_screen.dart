import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../data/services/program_engine.dart';
import '../../../domain/models/athlete_profile.dart';
import '../../core/theme.dart';
import '../../core/widgets/anatomy_viewport.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.repo,
    this.isRescanMode = false,
  });

  final SoloRepository repo;
  final bool isRescanMode;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final ImagePicker _picker = ImagePicker();
  final AnatomyViewportController _viewer = AnatomyViewportController();
  int _step = 0;

  late TextEditingController _nameCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _pushCtrl;
  late TextEditingController _pullCtrl;
  late TextEditingController _squatCtrl;
  late TextEditingController _plankCtrl;

  late AthleteProfile _draft;
  String? _draftFrontUrl;
  String? _draftBackUrl;
  String _scanStatusMsg = 'Take your Front & Back photos to map your real likeness & proportions onto the 3D body.';
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    _draft = widget.repo.profile;
    _draftFrontUrl = widget.repo.frontPhotoDataUrl;
    _draftBackUrl = widget.repo.backPhotoDataUrl;
    if (widget.isRescanMode) _step = 2;

    _nameCtrl = TextEditingController(text: _draft.displayName);
    _heightCtrl = TextEditingController(text: '${_draft.heightCm}');
    _weightCtrl = TextEditingController(text: _draft.weightKg.toStringAsFixed(0));
    _ageCtrl = TextEditingController(text: '${_draft.age}');
    _pushCtrl = TextEditingController(text: '${_draft.prs['pushup'] ?? 20}');
    _pullCtrl = TextEditingController(text: '${_draft.prs['pullup'] ?? 5}');
    _squatCtrl = TextEditingController(text: '${_draft.prs['squat'] ?? 40}');
    _plankCtrl = TextEditingController(text: '${_draft.prs['plank'] ?? 60}');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _ageCtrl.dispose();
    _pushCtrl.dispose();
    _pullCtrl.dispose();
    _squatCtrl.dispose();
    _plankCtrl.dispose();
    super.dispose();
  }

  void _syncNumbersFromFields() {
    final h = int.tryParse(_heightCtrl.text) ?? _draft.heightCm;
    final w = double.tryParse(_weightCtrl.text) ?? _draft.weightKg;
    final age = int.tryParse(_ageCtrl.text) ?? _draft.age;
    final prs = <String, int>{
      'pushup': (int.tryParse(_pushCtrl.text) ?? 0).clamp(0, 300),
      'pullup': (int.tryParse(_pullCtrl.text) ?? 0).clamp(0, 100),
      'squat': (int.tryParse(_squatCtrl.text) ?? 0).clamp(0, 400),
      'plank': (int.tryParse(_plankCtrl.text) ?? 20).clamp(0, 600),
    };
    _draft = _draft.copyWith(
      displayName: _nameCtrl.text.trim().isEmpty ? 'Athlete' : _nameCtrl.text.trim(),
      heightCm: h.clamp(120, 230),
      weightKg: w.clamp(35, 220),
      age: age.clamp(13, 90),
      prs: prs,
    );
  }

  Future<void> _captureSidePhoto(String side) async {
    if (_capturing) return;
    _capturing = true;
    try {
      final outfitHint = _draft.scanWithShirt
          ? 'Wear a fitted athletic t-shirt & shorts against a plain wall'
          : 'Shirtless + shorts against a plain wall for sharpest physique fit';

      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        backgroundColor: SoloColors.panel,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: SoloColors.cyan),
                title: Text('Take ${side.toUpperCase()} Photo (Camera)'),
                subtitle: Text(outfitHint),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: SoloColors.cyan),
                title: Text('Pick ${side.toUpperCase()} Photo from Gallery'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      );
      if (source == null) return;
      final file = await _picker.pickImage(source: source, maxWidth: 900, imageQuality: 82);
      if (file == null) return;

      final bytes = await File(file.path).readAsBytes();
      final dataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';

      final updatedPhotos = Map<String, String>.from(_draft.scanPhotos)..[side] = file.path;
      setState(() {
        if (side == 'front') _draftFrontUrl = dataUrl;
        if (side == 'back') _draftBackUrl = dataUrl;
        _draft = _draft.copyWith(
          scanPhotos: updatedPhotos,
          avatarAppearance: (_draftFrontUrl != null || _draftBackUrl != null)
              ? 'photo'
              : (_draft.scanWithShirt ? 'clothed' : 'shirtless'),
        );
        _scanStatusMsg = '✓ ${side.toUpperCase()} photo projected onto your 3D mesh & analyzing silhouette proportions...';
      });
      _viewer.snapAngle(side == 'back' ? 'back' : 'front');
    } catch (_) {
    } finally {
      _capturing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isRescanMode ? 'RE-SCAN & CALIBRATE' : 'SYSTEM INITIALIZATION',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 1.2),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  _StepTab(label: '1. Intake', active: _step == 0, onTap: () => setState(() => _step = 0)),
                  const SizedBox(width: 8),
                  _StepTab(label: '2. Max Test', active: _step == 1, onTap: () {
                    _syncNumbersFromFields();
                    setState(() => _step = 1);
                  }),
                  const SizedBox(width: 8),
                  _StepTab(label: '3. 4-Side 3D', active: _step == 2, onTap: () {
                    _syncNumbersFromFields();
                    setState(() => _step = 2);
                  }),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                child: switch (_step) {
                  0 => _buildStepIntake(),
                  1 => _buildStepMaxTest(),
                  _ => _buildStep4SideScan(),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepIntake() {
    final bmi = _draft.bmi.toStringAsFixed(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('SMART FULL INTAKE', style: TextStyle(color: SoloColors.cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
        const SizedBox(height: 4),
        const Text('Biometrics, Goals & Joint Safety', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        TextField(
          controller: _nameCtrl,
          decoration: const InputDecoration(labelText: 'Athlete Name (shown on Challenge boards)'),
          onChanged: (_) => _syncNumbersFromFields(),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _heightCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Height (cm)'),
                onChanged: (_) => setState(_syncNumbersFromFields),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _weightCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Weight (kg)'),
                onChanged: (_) => setState(_syncNumbersFromFields),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _ageCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Age'),
                onChanged: (_) => setState(_syncNumbersFromFields),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: SoloColors.cyan.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: SoloColors.borderDim),
          ),
          child: Text(
            'BMI $bmi • Bodyweight joint load & tendon volume auto-tuned from height & weight.',
            style: const TextStyle(color: SoloColors.cyan, fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 14),
        const Text('PRIMARY GOAL', style: TextStyle(color: SoloColors.textMuted, fontSize: 10.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 6,
          children: ['Build Muscle', 'Max Strength', 'High-Rep Endurance', 'Fat Loss', 'Balanced'].map((g) {
            final sel = _draft.primaryGoal == g;
            return ChoiceChip(
              label: Text(g),
              selected: sel,
              selectedColor: SoloColors.cyan,
              labelStyle: TextStyle(color: sel ? SoloColors.voidBg : SoloColors.textMain, fontWeight: FontWeight.w700),
              onSelected: (_) => setState(() => _draft = _draft.copyWith(primaryGoal: g)),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        const Text('TRAINING DAYS / WEEK', style: TextStyle(color: SoloColors.textMuted, fontSize: 10.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          children: [3, 4, 5, 6].map((d) {
            final sel = _draft.daysPerWeek == d;
            return ChoiceChip(
              label: Text('$d Days'),
              selected: sel,
              selectedColor: SoloColors.cyan,
              labelStyle: TextStyle(color: sel ? SoloColors.voidBg : SoloColors.textMain, fontWeight: FontWeight.w700),
              onSelected: (_) => setState(() => _draft = _draft.copyWith(daysPerWeek: d)),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        const Text('AVAILABLE GEAR (+ BODYWEIGHT)', style: TextStyle(color: SoloColors.textMuted, fontSize: 10.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 6,
          children: ['Bodyweight', 'Pull-Up Bar', 'Dumbbells', 'Resistance Bands', 'Running'].map((g) {
            final sel = _draft.gear.contains(g);
            return FilterChip(
              label: Text(g),
              selected: sel,
              selectedColor: SoloColors.cyan.withValues(alpha: 0.25),
              checkmarkColor: SoloColors.cyan,
              onSelected: (_) {
                final list = [..._draft.gear];
                if (sel) {
                  list.remove(g);
                } else {
                  list.add(g);
                }
                setState(() => _draft = _draft.copyWith(gear: list));
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        const Text('SENSITIVE JOINTS / INJURIES (AUTO-SWAPPED)', style: TextStyle(color: Color(0xFFFDA4AF), fontSize: 10.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 6,
          children: ['Wrists', 'Shoulders', 'Lower Back', 'Knees', 'Ankles'].map((j) {
            final sel = _draft.injuries.contains(j);
            return FilterChip(
              label: Text(j),
              selected: sel,
              selectedColor: SoloColors.crimson.withValues(alpha: 0.26),
              checkmarkColor: SoloColors.crimson,
              onSelected: (_) {
                final list = [..._draft.injuries];
                if (sel) {
                  list.remove(j);
                } else {
                  list.add(j);
                }
                setState(() => _draft = _draft.copyWith(injuries: list));
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              _syncNumbersFromFields();
              setState(() => _step = 1);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: SoloColors.cyan,
              foregroundColor: SoloColors.voidBg,
              padding: const EdgeInsets.symmetric(vertical: 14),
              textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.0),
            ),
            child: const Text('NEXT: AWAKENING MAX TEST →'),
          ),
        ),
      ],
    );
  }

  Widget _buildStepMaxTest() {
    final pushRx = ProgramEngine.prescribeMovement('pushup', _draft.prs['pushup'] ?? 0, _draft);
    final pullRx = ProgramEngine.prescribeMovement('pullup', _draft.prs['pullup'] ?? 0, _draft);
    final squatRx = ProgramEngine.prescribeMovement('squat', _draft.prs['squat'] ?? 0, _draft);
    final plankRx = ProgramEngine.prescribeMovement('plank', _draft.prs['plank'] ?? 0, _draft);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('AWAKENING EVALUATION', style: TextStyle(color: SoloColors.cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
        const SizedBox(height: 4),
        const Text('Enter Your 1-Set Maxes', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text(
          'Type 0 if you cannot do a full rep yet — the engine steps down cleanly. Score 30+ and it scales up!',
          style: TextStyle(color: SoloColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 14),
        _MaxTestCard(title: 'Push-Ups Max (1 Clean Set)', controller: _pushCtrl, rx: pushRx, onChanged: () => setState(_syncNumbersFromFields)),
        _MaxTestCard(title: 'Pull-Ups Max (1 Clean Set)', controller: _pullCtrl, rx: pullRx, onChanged: () => setState(_syncNumbersFromFields)),
        _MaxTestCard(title: 'Bodyweight Squats Max', controller: _squatCtrl, rx: squatRx, onChanged: () => setState(_syncNumbersFromFields)),
        _MaxTestCard(title: 'Forearm Plank Hold (seconds)', controller: _plankCtrl, rx: plankRx, onChanged: () => setState(_syncNumbersFromFields)),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              _syncNumbersFromFields();
              setState(() => _step = 2);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: SoloColors.cyan,
              foregroundColor: SoloColors.voidBg,
              padding: const EdgeInsets.symmetric(vertical: 14),
              textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.0),
            ),
            child: const Text('NEXT: 4-SIDE 3D BODY SCAN →'),
          ),
        ),
      ],
    );
  }

  Widget _buildStep4SideScan() {
    final p = _draft.proportions;
    final hasPhotos = _draftFrontUrl != null || _draftBackUrl != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('PERSONAL 3D BODY FIT', style: TextStyle(color: SoloColors.cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
        const SizedBox(height: 4),
        const Text('Your 3D Model & Outfit Mode', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),

        // Explicit With Shirt vs Shirtless Choice!
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: SoloColors.panel,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SoloColors.borderDim),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('PHOTO & 3D MODEL OUTFIT PREFERENCE', style: TextStyle(color: SoloColors.textMuted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.9)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('With Shirt (Default)')),
                      selected: _draft.scanWithShirt,
                      selectedColor: SoloColors.cyan,
                      labelStyle: TextStyle(
                        color: _draft.scanWithShirt ? SoloColors.voidBg : SoloColors.textMain,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() {
                        _draft = _draft.copyWith(
                          scanWithShirt: true,
                          avatarAppearance: _draft.avatarAppearance == 'shirtless' ? 'clothed' : _draft.avatarAppearance,
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Shirtless')),
                      selected: !_draft.scanWithShirt,
                      selectedColor: SoloColors.violet,
                      labelStyle: TextStyle(
                        color: !_draft.scanWithShirt ? Colors.white : SoloColors.textMain,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() {
                        _draft = _draft.copyWith(
                          scanWithShirt: false,
                          avatarAppearance: _draft.avatarAppearance == 'clothed' ? 'shirtless' : _draft.avatarAppearance,
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 4-Side Camera Slots
        Row(
          children: ['front', 'left', 'back', 'right'].map((side) {
            final done = _draft.scanPhotos.containsKey(side);
            return Expanded(
              child: GestureDetector(
                onTap: () => _captureSidePhoto(side),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: done ? SoloColors.emerald.withValues(alpha: 0.14) : SoloColors.panel,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: done ? SoloColors.emerald : SoloColors.borderDim),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        done ? Icons.check_circle_rounded : Icons.camera_alt_outlined,
                        size: 18,
                        color: done ? SoloColors.emerald : SoloColors.cyan,
                      ),
                      const SizedBox(height: 4),
                      Text(side.toUpperCase(), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),

        // Live 3-Mode Appearance Preview Pills
        Row(
          children: [
            _ModeBtn(
              label: 'SHIRT ON',
              active: _draft.avatarAppearance == 'clothed',
              onTap: () => setState(() => _draft = _draft.copyWith(avatarAppearance: 'clothed')),
            ),
            const SizedBox(width: 6),
            _ModeBtn(
              label: 'SHIRTLESS',
              active: _draft.avatarAppearance == 'shirtless',
              onTap: () => setState(() => _draft = _draft.copyWith(avatarAppearance: 'shirtless')),
            ),
            const SizedBox(width: 6),
            _ModeBtn(
              label: hasPhotos ? 'MY PHOTO 3D' : 'MY PHOTO (SCAN)',
              active: _draft.avatarAppearance == 'photo',
              enabled: hasPhotos,
              onTap: () => setState(() => _draft = _draft.copyWith(avatarAppearance: 'photo')),
            ),
          ],
        ),
        const SizedBox(height: 8),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: SoloColors.cyan.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: SoloColors.borderDim),
          ),
          child: Text(_scanStatusMsg, style: const TextStyle(fontSize: 11.5, color: SoloColors.textMain)),
        ),
        const SizedBox(height: 10),

        // Live 3D Sculpted Mesh + Photo Projection Preview
        Container(
          height: 280,
          decoration: BoxDecoration(
            color: SoloColors.obsidian,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SoloColors.borderBright),
          ),
          clipBehavior: Clip.antiAlias,
          child: AnatomyViewport(
            controller: _viewer,
            initialState: {
              'mode': 'targets',
              'clothMode': _draft.avatarAppearance,
              if (_draftFrontUrl != null) 'frontPhotoDataUrl': _draftFrontUrl,
              if (_draftBackUrl != null) 'backPhotoDataUrl': _draftBackUrl,
              'exercise': 'idle',
              'showCallouts': false,
              'morph': p.toJson(),
            },
            onPhotoProportions: (sh, wa) {
              if (!mounted) return;
              setState(() {
                _draft = _draft.copyWith(
                  proportions: _draft.proportions.copyWith(shoulderScale: sh, waistScale: wa),
                );
                _scanStatusMsg = '✓ Silhouette extracted from your photo! Shoulders ${(sh * 100).round()}%, Waist ${(wa * 100).round()}% (100% private on-device).';
              });
            },
          ),
        ),
        const SizedBox(height: 8),

        _MorphSlider(
          label: 'Shoulders',
          value: p.shoulderScale,
          min: 0.86,
          max: 1.22,
          onChanged: (v) => setState(() => _draft = _draft.copyWith(proportions: p.copyWith(shoulderScale: v))),
        ),
        _MorphSlider(
          label: 'Waist',
          value: p.waistScale,
          min: 0.84,
          max: 1.20,
          onChanged: (v) => setState(() => _draft = _draft.copyWith(proportions: p.copyWith(waistScale: v))),
        ),
        _MorphSlider(
          label: 'Limb Mass',
          value: p.limbThickness,
          min: 0.84,
          max: 1.22,
          onChanged: (v) => setState(() => _draft = _draft.copyWith(proportions: p.copyWith(limbThickness: v))),
        ),
        const SizedBox(height: 14),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: widget.repo.isBusyAction
                ? null
                : () async {
                    _syncNumbersFromFields();
                    if (widget.isRescanMode) {
                      await widget.repo.updateProfile(_draft, rebuildQuest: true);
                      if (mounted) Navigator.pop(context);
                    } else {
                      await widget.repo.completeOnboarding(_draft);
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: SoloColors.cyan,
              foregroundColor: SoloColors.voidBg,
              padding: const EdgeInsets.symmetric(vertical: 15),
              textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.1),
            ),
            child: Text(widget.isRescanMode ? 'SAVE 3D MODEL & PLAN' : 'BUILD MY PROGRAM & LAUNCH'),
          ),
        ),
      ],
    );
  }
}

class _ModeBtn extends StatelessWidget {
  const _ModeBtn({
    required this.label,
    required this.active,
    required this.onTap,
    this.enabled = true,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? SoloColors.cyan.withValues(alpha: 0.22) : SoloColors.panel,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? SoloColors.cyan : (enabled ? SoloColors.borderDim : Colors.white10),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: !enabled ? SoloColors.textDim : (active ? SoloColors.cyan : SoloColors.textMuted),
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _StepTab extends StatelessWidget {
  const _StepTab({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? SoloColors.cyan.withValues(alpha: 0.20) : SoloColors.panel,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: active ? SoloColors.cyan : SoloColors.borderDim),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : SoloColors.textMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _MaxTestCard extends StatelessWidget {
  const _MaxTestCard({
    required this.title,
    required this.controller,
    required this.rx,
    required this.onChanged,
  });

  final String title;
  final TextEditingController controller;
  final ProgressionPrescription rx;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: SoloColors.panel,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: SoloColors.borderDim),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
              SizedBox(
                width: 78,
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  onChanged: (_) => onChanged(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '→ ${rx.exerciseName} • ${rx.sets}×${rx.targetReps} ${rx.unit}',
            style: const TextStyle(color: SoloColors.cyan, fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
          const SizedBox(height: 2),
          Text(rx.note, style: const TextStyle(color: SoloColors.textMuted, fontSize: 11)),
        ],
      ),
    );
  }
}

class _MorphSlider extends StatelessWidget {
  const _MorphSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 78, child: Text(label, style: const TextStyle(color: SoloColors.textMuted, fontSize: 12))),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: SoloColors.cyan,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 40,
          child: Text('${(value * 100).round()}%', style: const TextStyle(fontSize: 11.5, color: SoloColors.cyan)),
        ),
      ],
    );
  }
}
