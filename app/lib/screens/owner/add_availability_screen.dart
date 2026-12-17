import 'package:flutter/material.dart';
import '../../models/machine.dart';
import '../../services/api_service.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/text_styles.dart';
import '../../widgets/govi_button.dart';

class AddAvailabilityScreen extends StatefulWidget {
  final String? preselectedMachineId;
  final List<MachineModel>? ownerMachines;

  const AddAvailabilityScreen({
    super.key,
    this.preselectedMachineId,
    this.ownerMachines,
  });

  @override
  State<AddAvailabilityScreen> createState() => _AddAvailabilityScreenState();
}

class _AddAvailabilityScreenState extends State<AddAvailabilityScreen> {
  List<MachineModel> _machines = [];
  String? _selectedMachineId;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  bool _morningSlot = true;
  bool _afternoonSlot = true;
  bool _repeatNext3Days = false;
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _loadError;

  String? _resolveSelectedMachineId(List<MachineModel> list) {
    if (list.isEmpty) return null;
    if (widget.preselectedMachineId != null &&
        list.any((m) => m.id == widget.preselectedMachineId)) {
      return widget.preselectedMachineId;
    }
    return list.first.id;
  }

  @override
  void initState() {
    super.initState();
    if (widget.ownerMachines != null) {
      _machines = List<MachineModel>.from(widget.ownerMachines!);
      _selectedMachineId = _resolveSelectedMachineId(_machines);
      _isLoading = false;
    } else {
      _loadMachines();
    }
  }

  @override
  void didUpdateWidget(covariant AddAvailabilityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ownerMachines != null && widget.ownerMachines != oldWidget.ownerMachines) {
      _machines = List<MachineModel>.from(widget.ownerMachines!);
      _selectedMachineId = _resolveSelectedMachineId(_machines);
      _isLoading = false;
    }
  }

  Future<void> _loadMachines() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final user = await ApiService.getMe();
      final list = user == null
          ? <MachineModel>[]
          : await ApiService.fetchMachines(ownerId: user.id);
      if (mounted) {
        setState(() {
          _machines = list;
          _selectedMachineId = _resolveSelectedMachineId(list);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.toString().replaceAll('Exception:', '').trim();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _submitSlots() async {
    if (_selectedMachineId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('කරුණාකර යන්ත්‍රයක් තෝරන්න.'), backgroundColor: GoviColors.danger),
      );
      return;
    }

    if (!_morningSlot && !_afternoonSlot) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('කරුණාකර අවම වශයෙන් එක් වේලා වාරයක් තෝරන්න.'), backgroundColor: GoviColors.danger),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final daysCount = _repeatNext3Days ? 3 : 1;
      final List<Map<String, dynamic>> slotsToCreate = [];

      for (int i = 0; i < daysCount; i++) {
        final d = _selectedDate.add(Duration(days: i));
        final dateStr = d.toISOString().split('T')[0];

        if (_morningSlot) {
          slotsToCreate.add({
            'slot_date': dateStr,
            'start_time': '07:00:00',
            'end_time': '12:00:00',
          });
        }

        if (_afternoonSlot) {
          slotsToCreate.add({
            'slot_date': dateStr,
            'start_time': '13:00:00',
            'end_time': '17:00:00',
          });
        }
      }

      final count = await ApiService.createAvailabilitySlots(_selectedMachineId!, slotsToCreate);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('සාර්ථකයි! වෙන්කිරීම් වාර $count ක් එක් කරන ලදී.'),
            backgroundColor: GoviColors.success,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('දෝෂය: ${e.toString()}'), backgroundColor: GoviColors.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GoviColors.background,
      appBar: AppBar(
        title: const Text('වේලාවන් එක් කරන්න (Add Slots)'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(GoviSpacing.screenPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('යන්ත්‍රය තෝරන්න (Select Machine)', style: GoviTextStyles.sectionTitle),
                  const SizedBox(height: GoviSpacing.xs),
                  if (_loadError != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(GoviSpacing.md),
                      decoration: BoxDecoration(
                        color: GoviColors.surface,
                        borderRadius: BorderRadius.circular(GoviSpacing.buttonRadius),
                        border: Border.all(color: GoviColors.danger),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'යන්ත්‍ර ලැයිස්තුව ලබාගැනීමට නොහැකි විය: $_loadError',
                            style: GoviTextStyles.caption.copyWith(color: GoviColors.danger),
                          ),
                          const SizedBox(height: GoviSpacing.xs),
                          OutlinedButton.icon(
                            onPressed: _loadMachines,
                            icon: const Icon(Icons.refresh, size: 16),
                            label: const Text('නැවත උත්සාහ කරන්න (Retry)'),
                          ),
                        ],
                      ),
                    )
                  else if (_machines.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(GoviSpacing.md),
                      decoration: BoxDecoration(
                        color: GoviColors.surface,
                        borderRadius: BorderRadius.circular(GoviSpacing.buttonRadius),
                        border: Border.all(color: GoviColors.border),
                      ),
                      child: Text(
                        'ඔබගේ ගිණුමට යන්ත්‍ර කිසිවක් ලියාපදිංචි කර නැත. පළමුව යන්ත්‍රයක් එක් කරන්න. (No machines registered under your account.)',
                        style: GoviTextStyles.caption.copyWith(color: GoviColors.danger),
                      ),
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: _selectedMachineId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.precision_manufacturing_rounded, color: GoviColors.primary),
                      ),
                      items: _machines.map((m) {
                        return DropdownMenuItem(
                          value: m.id,
                          child: Text(
                            '${m.brand} ${m.modelName ?? ""} (${m.machineTypeSinhala})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedMachineId = val),
                    ),

                  const SizedBox(height: GoviSpacing.lg),

                  const Text('දිනය (Date)', style: GoviTextStyles.sectionTitle),
                  const SizedBox(height: GoviSpacing.xs),
                  InkWell(
                    onTap: () async {
                      final now = DateTime.now();
                      final today = DateTime(now.year, now.month, now.day);
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
                        firstDate: today,
                        lastDate: today.add(const Duration(days: 60)),
                      );
                      if (picked != null) setState(() => _selectedDate = picked);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: GoviColors.surface,
                        borderRadius: BorderRadius.circular(GoviSpacing.buttonRadius),
                        border: Border.all(color: GoviColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, color: GoviColors.primary, size: 20),
                          const SizedBox(width: GoviSpacing.sm),
                          Expanded(
                            child: Text(
                              _selectedDate.toISOString().split('T')[0],
                              style: GoviTextStyles.bodyBold,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: GoviSpacing.xs),
                          const Text(
                            'වෙනස් කරන්න',
                            style: TextStyle(color: GoviColors.primary, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: GoviSpacing.lg),

                  const Text('වේලා වාර (Time Blocks)', style: GoviTextStyles.sectionTitle),
                  const SizedBox(height: GoviSpacing.xs),
                  CheckboxListTile(
                    title: const Text('උදෑසන වාරය (Morning)', style: GoviTextStyles.bodyBold),
                    subtitle: const Text('07:00 AM - 12:00 PM'),
                    activeColor: GoviColors.primary,
                    value: _morningSlot,
                    onChanged: (val) => setState(() => _morningSlot = val ?? false),
                  ),
                  CheckboxListTile(
                    title: const Text('සවස වාරය (Afternoon)', style: GoviTextStyles.bodyBold),
                    subtitle: const Text('01:00 PM - 05:00 PM'),
                    activeColor: GoviColors.primary,
                    value: _afternoonSlot,
                    onChanged: (val) => setState(() => _afternoonSlot = val ?? false),
                  ),

                  const SizedBox(height: GoviSpacing.md),

                  SwitchListTile(
                    title: const Text('මීළඟ දින 3 සඳහාම නැවත එක් කරන්න', style: GoviTextStyles.bodyBold),
                    subtitle: const Text('Repeat for next 3 consecutive days'),
                    activeColor: GoviColors.primary,
                    value: _repeatNext3Days,
                    onChanged: (val) => setState(() => _repeatNext3Days = val),
                  ),

                  const SizedBox(height: GoviSpacing.xl),

                  GoviButton(
                    label: _isSubmitting ? 'සුරකිමින්...' : 'වේලාවන් සුරකින්න (Publish Slots)',
                    icon: Icons.check_circle_outline_rounded,
                    isLoading: _isSubmitting,
                    onPressed: _machines.isEmpty ? null : _submitSlots,
                  ),
                ],
              ),
            ),
    );
  }
}

extension on DateTime {
  String toISOString() => toIso8601String();
}
