import 'package:flutter/material.dart';
import '../../models/availability_slot.dart';
import '../../models/machine.dart';
import '../../services/api_service.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/text_styles.dart';
import '../../widgets/govi_button.dart';
import '../../widgets/govi_card.dart';

class AddEditMachineScreen extends StatefulWidget {
  final MachineModel? machineToEdit;

  const AddEditMachineScreen({super.key, this.machineToEdit});

  @override
  State<AddEditMachineScreen> createState() => _AddEditMachineScreenState();
}

class _AddEditMachineScreenState extends State<AddEditMachineScreen> {
  late MachineType _selectedType;
  late TextEditingController _brandController;
  DriveType? _selectedDriveType;
  late TextEditingController _modelController;
  late TextEditingController _rateController;
  late RateUnit _selectedRateUnit;
  late TextEditingController _photoUrlController;
  List<String> _availableGnDivisions = [];
  final Set<String> _selectedGnDivisions = {};

  bool _isLoading = false;
  String? _errorMessage;

  // Section 8: Available Time Slots
  late bool _addTimeSlots;
  DateTime _slotDate = DateTime.now().add(const Duration(days: 1));
  bool _morningSlot = true;
  bool _afternoonSlot = true;
  bool _customSlot = false;
  TimeOfDay _customStartTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _customEndTime = const TimeOfDay(hour: 18, minute: 0);
  bool _repeatNext3Days = false;
  List<AvailabilitySlotModel> _existingSlots = [];
  bool _loadingSlots = false;
  bool _savingSlotsOnly = false;

  @override
  void initState() {
    super.initState();
    final m = widget.machineToEdit;
    _selectedType = m?.machineType ?? MachineType.fourWheelTractor;
    _brandController = TextEditingController(text: m?.brand ?? '');
    _selectedDriveType = m?.driveType ?? (_selectedType == MachineType.fourWheelTractor ? DriveType.fourWheel : null);
    _modelController = TextEditingController(text: m?.modelName ?? '');
    _rateController = TextEditingController(text: m != null ? m.rateAmount.toStringAsFixed(0) : '');
    _selectedRateUnit = m?.rateUnit ?? RateUnit.hour;
    _photoUrlController = TextEditingController(text: m?.photoUrl ?? '');

    if (m != null) {
      _selectedGnDivisions.addAll(m.serviceGnDivisions);
      _addTimeSlots = false;
      _loadExistingSlots();
    } else {
      _addTimeSlots = true;
    }

    _loadGnDivisions();
  }

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _rateController.dispose();
    _photoUrlController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingSlots() async {
    final m = widget.machineToEdit;
    if (m == null) return;
    setState(() => _loadingSlots = true);
    try {
      final slots = await ApiService.fetchMachineSlots(m.id);
      if (mounted) {
        setState(() {
          _existingSlots = slots;
          _loadingSlots = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingSlots = false);
    }
  }

  String _formatDateYmd(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  String _formatTimeOfDay24(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m:00';
  }

  String? _validateTimeSlotSelection() {
    if (!_morningSlot && !_afternoonSlot && !_customSlot) {
      return 'කරුණාකර අවම වශයෙන් එක් වේලා වාරයක් තෝරන්න (Select at least one time block).';
    }
    if (_customSlot) {
      final startMinutes = _customStartTime.hour * 60 + _customStartTime.minute;
      final endMinutes = _customEndTime.hour * 60 + _customEndTime.minute;
      if (endMinutes <= startMinutes) {
        return 'අවසන් වේලාව ආරම්භක වේලාවට පසු විය යුතුය (End time must be after start time).';
      }
    }
    return null;
  }

  List<Map<String, dynamic>> _buildSlotsPayload() {
    final daysCount = _repeatNext3Days ? 3 : 1;
    final List<Map<String, dynamic>> slots = [];

    for (int i = 0; i < daysCount; i++) {
      final dateStr = _formatDateYmd(_slotDate.add(Duration(days: i)));
      if (_morningSlot) {
        slots.add({
          'slot_date': dateStr,
          'start_time': '07:00:00',
          'end_time': '12:00:00',
        });
      }
      if (_afternoonSlot) {
        slots.add({
          'slot_date': dateStr,
          'start_time': '13:00:00',
          'end_time': '17:00:00',
        });
      }
      if (_customSlot) {
        slots.add({
          'slot_date': dateStr,
          'start_time': _formatTimeOfDay24(_customStartTime),
          'end_time': _formatTimeOfDay24(_customEndTime),
        });
      }
    }

    return slots;
  }

  Future<void> _addSlotsNowForExistingMachine() async {
    final m = widget.machineToEdit;
    if (m == null) return;

    final errMsg = _validateTimeSlotSelection();
    if (errMsg != null) {
      setState(() => _errorMessage = errMsg);
      return;
    }

    setState(() {
      _savingSlotsOnly = true;
      _errorMessage = null;
    });

    try {
      final slots = _buildSlotsPayload();
      final count = await ApiService.createAvailabilitySlots(m.id, slots);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('සාර්ථකයි! වෙන්කිරීම් වාර $count ක් එක් කරන ලදී.'),
            backgroundColor: GoviColors.success,
          ),
        );
        setState(() {
          _savingSlotsOnly = false;
          _addTimeSlots = false;
        });
        await _loadExistingSlots();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _savingSlotsOnly = false;
          _errorMessage = e.toString().replaceAll('Exception:', '').trim();
        });
      }
    }
  }

  Future<void> _deleteSlot(AvailabilitySlotModel slot) async {
    try {
      await ApiService.deleteAvailabilitySlot(slot.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('වේලාව ඉවත් කරන ලදී.'), backgroundColor: GoviColors.success),
        );
        await _loadExistingSlots();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('දෝෂය: ${e.toString()}'), backgroundColor: GoviColors.danger),
        );
      }
    }
  }

  Future<void> _loadGnDivisions() async {
    final list = await ApiService.asyncFetchGnDivisions();
    if (mounted) {
      setState(() {
        _availableGnDivisions = list;
        if (widget.machineToEdit == null && _selectedGnDivisions.isEmpty && list.isNotEmpty) {
          _selectedGnDivisions.add(list.first);
        }
      });
    }
  }

  Future<void> _saveMachine() async {
    final brand = _brandController.text.trim();
    if (brand.isEmpty) {
      setState(() => _errorMessage = 'යන්ත්‍රයේ වෙළඳනාමය (Brand) ඇතුළත් කරන්න.');
      return;
    }

    if (_selectedType == MachineType.fourWheelTractor && _selectedDriveType == null) {
      setState(() => _errorMessage = 'හතර රෝද ට්‍රැක්ටර් සඳහා ධාවන මාදිලිය (2WD හෝ 4WD) තෝරන්න.');
      return;
    }

    final rate = double.tryParse(_rateController.text.trim());
    if (rate == null || rate <= 0) {
      setState(() => _errorMessage = 'වලංගු අයකිරීමේ මුදලක් ඇතුළත් කරන්න.');
      return;
    }

    if (_selectedGnDivisions.isEmpty) {
      setState(() => _errorMessage = 'අවම වශයෙන් එක් සේවා වසමක් (GN Division) තෝරන්න.');
      return;
    }

    if (_addTimeSlots) {
      final slotErr = _validateTimeSlotSelection();
      if (slotErr != null) {
        setState(() => _errorMessage = slotErr);
        return;
      }
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      late final MachineModel savedMachine;
      if (widget.machineToEdit == null) {
        // Create new
        savedMachine = await ApiService.createMachine(
          machineType: _selectedType,
          brand: brand,
          driveType: _selectedType == MachineType.fourWheelTractor ? _selectedDriveType : null,
          modelName: _modelController.text.trim(),
          rateAmount: rate,
          rateUnit: _selectedRateUnit,
          photoUrl: _photoUrlController.text.trim(),
          serviceGnDivisions: _selectedGnDivisions.toList(),
        );
      } else {
        // Update existing
        savedMachine = await ApiService.updateMachine(
          id: widget.machineToEdit!.id,
          machineType: _selectedType,
          brand: brand,
          driveType: _selectedType == MachineType.fourWheelTractor ? _selectedDriveType : null,
          modelName: _modelController.text.trim(),
          rateAmount: rate,
          rateUnit: _selectedRateUnit,
          photoUrl: _photoUrlController.text.trim(),
          serviceGnDivisions: _selectedGnDivisions.toList(),
        );
      }

      if (_addTimeSlots) {
        final slots = _buildSlotsPayload();
        if (slots.isNotEmpty) {
          await ApiService.createAvailabilitySlots(savedMachine.id, slots);
        }
      }

      if (!mounted) return;
      Navigator.of(context).pop(true); // Return success
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.machineToEdit != null;

    return Scaffold(
      backgroundColor: GoviColors.background,
      appBar: AppBar(
        title: Text(isEditing ? 'යන්ත්‍රය සංස්කරණය (Edit)' : 'නව යන්ත්‍රයක් එක්කරන්න (Add Machine)'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(GoviSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Machine Type (4 big tiles)
              const Text('1. යන්ත්‍ර වර්ගය (Machine Type):', style: GoviTextStyles.bodyBold),
              const SizedBox(height: GoviSpacing.xs),
              _buildMachineTypeGrid(),
              const SizedBox(height: GoviSpacing.lg),

              // 2. Brand (text field typed by owner)
              const Text('2. වෙළඳ නාමය (Brand):', style: GoviTextStyles.bodyBold),
              const SizedBox(height: GoviSpacing.xs),
              TextField(
                controller: _brandController,
                decoration: const InputDecoration(
                  hintText: 'උදා: Massey Ferguson, Kubota, John Deere, Tafe',
                  prefixIcon: Icon(Icons.branding_watermark_outlined),
                ),
              ),
              const SizedBox(height: GoviSpacing.lg),

              // 3. Drive Type dropdown (2WD / 4WD) - ONLY FOR FOUR-WHEEL TRACTOR
              if (_selectedType == MachineType.fourWheelTractor) ...[
                const Text('3. ධාවන මාදිලිය (Drive Type - 2WD/4WD):', style: GoviTextStyles.bodyBold),
                const SizedBox(height: GoviSpacing.xs),
                DropdownButtonFormField<DriveType>(
                  initialValue: _selectedDriveType ?? DriveType.fourWheel,
                  isExpanded: true,
                  items: DriveType.values.map((d) {
                    return DropdownMenuItem(
                      value: d,
                      child: Text(d.label, style: GoviTextStyles.body, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedDriveType = val),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.settings_outlined),
                  ),
                ),
                const SizedBox(height: GoviSpacing.lg),
              ],

              // 4. Model Name (optional)
              const Text('4. මෝඩලය (Model Name - Optional):', style: GoviTextStyles.bodyBold),
              const SizedBox(height: GoviSpacing.xs),
              TextField(
                controller: _modelController,
                decoration: const InputDecoration(
                  hintText: 'උදා: 240, 5050D, L4508',
                  prefixIcon: Icon(Icons.tag_rounded),
                ),
              ),
              const SizedBox(height: GoviSpacing.lg),

              // 5. Rate + Unit (segmented control)
              const Text('5. කුලී අයකිරීම (Rental Rate):', style: GoviTextStyles.bodyBold),
              const SizedBox(height: GoviSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _rateController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: '3500',
                        prefixText: 'රු. ',
                      ),
                    ),
                  ),
                  const SizedBox(width: GoviSpacing.sm),
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<RateUnit>(
                      initialValue: _selectedRateUnit,
                      isExpanded: true,
                      items: RateUnit.values.map((u) {
                        return DropdownMenuItem(
                          value: u,
                          child: Text(
                            u.label,
                            style: GoviTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedRateUnit = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GoviSpacing.lg),

              // 6. GN Divisions Served (Multi-select chips)
              const Text('6. සේවා සපයන පදවිය වසම් (GN Divisions):', style: GoviTextStyles.bodyBold),
              const SizedBox(height: GoviSpacing.xs),
              Wrap(
                spacing: GoviSpacing.xs,
                runSpacing: GoviSpacing.xs,
                children: _availableGnDivisions.map((division) {
                  final isSelected = _selectedGnDivisions.contains(division);
                  return FilterChip(
                    selected: isSelected,
                    label: Text(division),
                    selectedColor: GoviColors.primarySoft,
                    checkmarkColor: GoviColors.primary,
                    labelStyle: GoviTextStyles.caption.copyWith(
                      color: isSelected ? GoviColors.primaryDark : GoviColors.textPrimary,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedGnDivisions.add(division);
                        } else {
                          _selectedGnDivisions.remove(division);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: GoviSpacing.lg),

              // Photo URL (optional)
              const Text('7. ඡායාරූප සබැඳිය (Photo URL - Optional):', style: GoviTextStyles.bodyBold),
              const SizedBox(height: GoviSpacing.xs),
              TextField(
                controller: _photoUrlController,
                decoration: const InputDecoration(
                  hintText: 'https://...',
                  prefixIcon: Icon(Icons.photo_camera_outlined),
                ),
              ),
              const SizedBox(height: GoviSpacing.lg),

              // 8. Available Time Slots
              const Text('8. ලබාගත හැකි වේලාවන් (Available Time Slots):', style: GoviTextStyles.bodyBold),
              const SizedBox(height: GoviSpacing.xs),
              _buildTimeSlotsSection(isEditing),

              if (_errorMessage != null) ...[
                const SizedBox(height: GoviSpacing.md),
                Text(_errorMessage!, style: GoviTextStyles.caption.copyWith(color: GoviColors.danger)),
              ],

              const SizedBox(height: GoviSpacing.xl),
              GoviButton(
                label: isEditing ? 'වෙනස්කම් සුරකින්න (Save Changes)' : 'යන්ත්‍රය ඇතුළත් කරන්න (Publish)',
                icon: Icons.check_circle_rounded,
                isLoading: _isLoading,
                onPressed: _saveMachine,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeSlotsSection(bool isEditing) {
    return Material(
      color: GoviColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GoviSpacing.cardRadius),
        side: const BorderSide(color: GoviColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(GoviSpacing.md),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isEditing) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'දැනට ඇති වේලාවන් (Upcoming Slots)',
                    style: GoviTextStyles.caption,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_loadingSlots)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: GoviSpacing.xs),
            if (!_loadingSlots && _existingSlots.isEmpty)
              Text(
                'තවමත් වේලාවන් එක් කර නැත (No upcoming slots).',
                style: GoviTextStyles.caption.copyWith(color: GoviColors.textSecondary),
              )
            else if (_existingSlots.isNotEmpty)
              Column(
                children: _existingSlots.map((slot) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: GoviColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: GoviColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.schedule_rounded, size: 16, color: GoviColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${slot.slotDate} • ${slot.formattedTimeRange}',
                            style: GoviTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          slot.status.toUpperCase(),
                          style: GoviTextStyles.caption.copyWith(
                            color: slot.isOpen ? GoviColors.success : GoviColors.accentDark,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                        if (slot.isOpen)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.delete_outline, size: 18, color: GoviColors.danger),
                            tooltip: 'ඉවත් කරන්න',
                            onPressed: () => _deleteSlot(slot),
                          ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            const Divider(height: GoviSpacing.lg, color: GoviColors.border),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              isEditing ? 'නව වේලාවන් එක් කරන්න (Add New Slots)' : 'යන්ත්‍රය සමඟ වේලාවන් එක් කරන්න',
              style: GoviTextStyles.bodyBold,
            ),
            subtitle: const Text(
              'ගොවීන්ට වෙන්කරවා ගත හැකි දින සහ වේලාවන්',
              style: GoviTextStyles.caption,
            ),
            activeColor: GoviColors.primary,
            value: _addTimeSlots,
            onChanged: (val) => setState(() => _addTimeSlots = val),
          ),
          if (_addTimeSlots) ...[
            const SizedBox(height: GoviSpacing.sm),
            InkWell(
              onTap: () async {
                final now = DateTime.now();
                final today = DateTime(now.year, now.month, now.day);
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _slotDate.isBefore(today) ? today : _slotDate,
                  firstDate: today,
                  lastDate: today.add(const Duration(days: 60)),
                );
                if (picked != null) setState(() => _slotDate = picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: GoviColors.background,
                  borderRadius: BorderRadius.circular(GoviSpacing.buttonRadius),
                  border: Border.all(color: GoviColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, color: GoviColors.primary, size: 18),
                    const SizedBox(width: GoviSpacing.sm),
                    Expanded(
                      child: Text(
                        _formatDateYmd(_slotDate),
                        style: GoviTextStyles.bodyBold,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Text(
                      'වෙනස් කරන්න',
                      style: TextStyle(color: GoviColors.primary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: GoviSpacing.xs),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('උදෑසන වාරය (Morning)', style: GoviTextStyles.bodyBold),
              subtitle: const Text('07:00 AM - 12:00 PM'),
              activeColor: GoviColors.primary,
              value: _morningSlot,
              onChanged: (val) => setState(() => _morningSlot = val ?? false),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('සවස වාරය (Afternoon)', style: GoviTextStyles.bodyBold),
              subtitle: const Text('01:00 PM - 05:00 PM'),
              activeColor: GoviColors.primary,
              value: _afternoonSlot,
              onChanged: (val) => setState(() => _afternoonSlot = val ?? false),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('වෙනත් වේලාවක් (Custom Time)', style: GoviTextStyles.bodyBold),
              subtitle: Text(
                '${_customStartTime.format(context)} - ${_customEndTime.format(context)}',
              ),
              activeColor: GoviColors.primary,
              value: _customSlot,
              onChanged: (val) => setState(() => _customSlot = val ?? false),
            ),
            if (_customSlot) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _customStartTime,
                        );
                        if (picked != null) setState(() => _customStartTime = picked);
                      },
                      icon: const Icon(Icons.access_time, size: 16),
                      label: Text('ආරම්භය: ${_customStartTime.format(context)}', overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  const SizedBox(width: GoviSpacing.xs),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _customEndTime,
                        );
                        if (picked != null) setState(() => _customEndTime = picked);
                      },
                      icon: const Icon(Icons.access_time_filled, size: 16),
                      label: Text('අවසානය: ${_customEndTime.format(context)}', overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GoviSpacing.xs),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('මීළඟ දින 3 සඳහාම නැවත එක් කරන්න', style: GoviTextStyles.caption),
              activeColor: GoviColors.primary,
              value: _repeatNext3Days,
              onChanged: (val) => setState(() => _repeatNext3Days = val),
            ),
            if (isEditing) ...[
              const SizedBox(height: GoviSpacing.xs),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _savingSlotsOnly ? null : _addSlotsNowForExistingMachine,
                  icon: _savingSlotsOnly
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.more_time_rounded, size: 18),
                  label: Text(_savingSlotsOnly ? 'එක් කරමින්...' : 'වේලාවන් දැන් එක් කරන්න (Add Time Slots)'),
                ),
              ),
            ],
          ],
        ],
        ),
      ),
    );
  }

  Widget _buildMachineTypeGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: GoviSpacing.sm,
      crossAxisSpacing: GoviSpacing.sm,
      childAspectRatio: 2.2,
      children: MachineType.values.map((type) {
        final isSelected = _selectedType == type;
        return GoviCard(
          padding: const EdgeInsets.symmetric(horizontal: GoviSpacing.sm, vertical: GoviSpacing.xs),
          onTap: () {
            setState(() {
              _selectedType = type;
              if (type == MachineType.fourWheelTractor && _selectedDriveType == null) {
                _selectedDriveType = DriveType.fourWheel;
              } else if (type != MachineType.fourWheelTractor) {
                _selectedDriveType = null;
              }
            });
          },
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                color: isSelected ? GoviColors.primary : GoviColors.textSecondary,
                size: 20.0,
              ),
              const SizedBox(width: GoviSpacing.xs),
              Expanded(
                child: Text(
                  type.sinhalaLabel,
                  style: GoviTextStyles.caption.copyWith(
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? GoviColors.primaryDark : GoviColors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
