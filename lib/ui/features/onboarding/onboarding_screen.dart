import 'package:flutter/material.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../data/services/program_engine.dart';
import '../../../domain/models/athlete_profile.dart';
import '../../core/theme.dart';
import '../../core/widgets/solo_hud.dart';

/// Streamlined 2-Step Monarch System Calibration (Biometrics/Goals + Awakening Max Test).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.repo,
    this.isEditMode = false,
  });

  final SoloRepository repo;
  final bool isEditMode;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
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

  @override
  void initState() {
    super.initState();
    _draft = widget.repo.profile;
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

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditMode ? 'RECALIBRATE SYSTEM' : 'SYSTEM INITIALIZATION',
          style: SoloText.display(19, letterSpacing: 1.6),
        ),
      ),
      body: HolographicBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    _StepTab(
                      label: '1. BIOMETRICS & GOALS',
                      active: _step == 0,
                      accent: solo.accent,
                      onTap: () => setState(() => _step = 0),
                    ),
                    const SizedBox(width: 8),
                    _StepTab(
                      label: '2. AWAKENING MAX TEST',
                      active: _step == 1,
                      accent: solo.accent,
                      onTap: () {
                        _syncNumbersFromFields();
                        setState(() => _step = 1);
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  child: _step == 0 ? _buildStepIntake(solo) : _buildStepMaxTest(solo),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepIntake(SoloTokens solo) {
    final bmi = _draft.bmi.toStringAsFixed(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('[ SMART FULL INTAKE ]', style: SoloText.label(10.5, color: solo.accent)),
        Text('Biometrics, Goals & Joint Safety', style: SoloText.display(22)),
        const SizedBox(height: 14),
        TextField(
          controller: _nameCtrl,
          decoration: const InputDecoration(labelText: 'Hunter Name (shown on Challenge boards)'),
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
            color: solo.accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: solo.borderDim),
          ),
          child: Text(
            'BMI $bmi • Bodyweight joint load & tendon volume auto-tuned from height & weight.',
            style: SoloText.mono(11, color: solo.accent),
          ),
        ),
        const SizedBox(height: 14),
        Text('3D ANATOMY RIG', style: SoloText.label(10.5, color: SoloColors.textMuted)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: ['Male', 'Female'].map((s) {
            final sel = _draft.sex == s;
            return ChoiceChip(
              label: Text(s),
              selected: sel,
              selectedColor: solo.accent,
              labelStyle: SoloText.body(12.5, color: sel ? SoloColors.voidBg : SoloColors.textMain, weight: FontWeight.w700),
              onSelected: (_) => setState(() => _draft = _draft.copyWith(sex: s)),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        Text('PRIMARY GOAL', style: SoloText.label(10.5, color: SoloColors.textMuted)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 6,
          children: ['Build Muscle', 'Max Strength', 'High-Rep Endurance', 'Fat Loss', 'Balanced'].map((g) {
            final sel = _draft.primaryGoal == g;
            return ChoiceChip(
              label: Text(g),
              selected: sel,
              selectedColor: solo.accent,
              labelStyle: SoloText.body(12, color: sel ? SoloColors.voidBg : SoloColors.textMain, weight: FontWeight.w700),
              onSelected: (_) => setState(() => _draft = _draft.copyWith(primaryGoal: g)),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        Text('TRAINING DAYS / WEEK', style: SoloText.label(10.5, color: SoloColors.textMuted)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          children: [3, 4, 5, 6].map((d) {
            final sel = _draft.daysPerWeek == d;
            return ChoiceChip(
              label: Text('$d Days'),
              selected: sel,
              selectedColor: solo.accent,
              labelStyle: SoloText.body(12, color: sel ? SoloColors.voidBg : SoloColors.textMain, weight: FontWeight.w700),
              onSelected: (_) => setState(() => _draft = _draft.copyWith(daysPerWeek: d)),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        Text('AVAILABLE GEAR (+ BODYWEIGHT)', style: SoloText.label(10.5, color: SoloColors.textMuted)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 6,
          children: ['Bodyweight', 'Pull-Up Bar', 'Dumbbells', 'Resistance Bands', 'Running'].map((g) {
            final sel = _draft.gear.contains(g);
            return FilterChip(
              label: Text(g),
              selected: sel,
              selectedColor: solo.accent.withValues(alpha: 0.25),
              checkmarkColor: solo.accent,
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
        Text('SENSITIVE JOINTS / INJURIES (AUTO-SWAPPED)', style: SoloText.label(10.5, color: const Color(0xFFFDA4AF))),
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
          child: TactileSystemButton(
            label: 'NEXT: AWAKENING MAX TEST →',
            onPressed: () {
              _syncNumbersFromFields();
              setState(() => _step = 1);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStepMaxTest(SoloTokens solo) {
    final pushRx = ProgramEngine.prescribeMovement('pushup', _draft.prs['pushup'] ?? 0, _draft);
    final pullRx = ProgramEngine.prescribeMovement('pullup', _draft.prs['pullup'] ?? 0, _draft);
    final squatRx = ProgramEngine.prescribeMovement('squat', _draft.prs['squat'] ?? 0, _draft);
    final plankRx = ProgramEngine.prescribeMovement('plank', _draft.prs['plank'] ?? 0, _draft);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('[ AWAKENING EVALUATION ]', style: SoloText.label(10.5, color: solo.accent)),
        Text('Enter Your 1-Set Maxes', style: SoloText.display(22)),
        const SizedBox(height: 4),
        Text(
          'Type 0 if you cannot do a full rep yet — the engine steps down safely. Score 30+ and it unlocks harder leverage progressions!',
          style: SoloText.body(12, color: SoloColors.textMuted),
        ),
        const SizedBox(height: 14),
        _MaxTestCard(title: 'Push-Ups Max (1 Clean Set)', controller: _pushCtrl, rx: pushRx, onChanged: () => setState(_syncNumbersFromFields)),
        _MaxTestCard(title: 'Pull-Ups Max (1 Clean Set)', controller: _pullCtrl, rx: pullRx, onChanged: () => setState(_syncNumbersFromFields)),
        _MaxTestCard(title: 'Bodyweight Squats Max', controller: _squatCtrl, rx: squatRx, onChanged: () => setState(_syncNumbersFromFields)),
        _MaxTestCard(title: 'Forearm Plank Hold (seconds)', controller: _plankCtrl, rx: plankRx, onChanged: () => setState(_syncNumbersFromFields)),
        const SizedBox(height: 12),

        SystemWindowCard(
          chamfer: 12,
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('3D ANATOMY DISPLAY STYLE', style: SoloText.label(10, color: SoloColors.textMuted)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Full Anatomy')),
                      selected: _draft.avatarAppearance == 'anatomy',
                      selectedColor: solo.accent,
                      labelStyle: SoloText.body(
                        12,
                        color: _draft.avatarAppearance == 'anatomy' ? SoloColors.voidBg : SoloColors.textMain,
                        weight: FontWeight.w700,
                      ),
                      onSelected: (_) => setState(() => _draft = _draft.copyWith(avatarAppearance: 'anatomy')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Suit X-Ray')),
                      selected: _draft.avatarAppearance == 'suit',
                      selectedColor: solo.secondary,
                      labelStyle: SoloText.body(
                        12,
                        color: _draft.avatarAppearance == 'suit' ? Colors.white : SoloColors.textMain,
                        weight: FontWeight.w700,
                      ),
                      onSelected: (_) => setState(() => _draft = _draft.copyWith(avatarAppearance: 'suit')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        SizedBox(
          width: double.infinity,
          child: TactileSystemButton(
            label: widget.isEditMode ? 'SAVE & REBUILD PLAN' : 'BUILD MY PROGRAM & LAUNCH',
            loading: widget.repo.isBusyAction,
            onPressed: widget.repo.isBusyAction
                ? null
                : () async {
                    _syncNumbersFromFields();
                    if (widget.isEditMode) {
                      await widget.repo.updateProfile(_draft, rebuildQuest: true);
                      if (mounted) Navigator.pop(context);
                    } else {
                      await widget.repo.completeOnboarding(_draft);
                    }
                  },
          ),
        ),
      ],
    );
  }
}

class _StepTab extends StatelessWidget {
  const _StepTab({required this.label, required this.active, required this.accent, required this.onTap});
  final String label;
  final bool active;
  final Color accent;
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
            color: active ? accent.withValues(alpha: 0.20) : context.solo.panel,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: active ? accent : context.solo.borderDim),
          ),
          child: Text(
            label,
            style: SoloText.label(10.5, color: active ? Colors.white : SoloColors.textMuted),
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
    final solo = context.solo;
    return SystemWindowCard(
      margin: const EdgeInsets.only(bottom: 10),
      chamfer: 10,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: SoloText.body(13.5, weight: FontWeight.w700))),
              SizedBox(
                width: 78,
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: SoloText.mono(18, color: Colors.white),
                  onChanged: (_) => onChanged(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '→ ${rx.exerciseName} • ${rx.sets}×${rx.targetReps} ${rx.unit}',
            style: SoloText.mono(12, color: solo.accent),
          ),
          const SizedBox(height: 2),
          Text(rx.note, style: SoloText.body(11, color: SoloColors.textMuted)),
        ],
      ),
    );
  }
}
