import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/faculty_service.dart';

class AssignTaskScreen extends StatefulWidget {
  final UserModel user;
  final dynamic preSelectedOfficeBoy;

  const AssignTaskScreen({
    super.key,
    required this.user,
    this.preSelectedOfficeBoy,
  });

  @override
  State<AssignTaskScreen> createState() => _AssignTaskScreenState();
}

class _AssignTaskScreenState extends State<AssignTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  List<dynamic> _officeBoys = [];
  List<dynamic> _locations = [];

  dynamic _selectedOfficeBoy;
  dynamic _selectedLocation;
  TimeOfDay? _selectedTime;

  bool _isLoadingData = true;
  bool _isSubmitting = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadDropdownData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadDropdownData() async {
    try {
      setState(() {
        _isLoadingData = true;
        _loadError = null;
      });

      final results = await Future.wait([
        FacultyService.getOfficeBoysByFaculty(widget.user.id),
        FacultyService.getLocations(),
      ]);

      setState(() {
        _officeBoys = results[0];
        _locations = results[1];

        // Pre-select office boy if passed from dashboard
        if (widget.preSelectedOfficeBoy != null) {
          _selectedOfficeBoy = _officeBoys.firstWhere(
            (ob) => ob['id'] == widget.preSelectedOfficeBoy['id'],
            orElse: () => _officeBoys.isNotEmpty ? _officeBoys[0] : null,
          );
        }

        _isLoadingData = false;
      });
    } catch (e) {
      setState(() {
        _loadError = e.toString().replaceAll('Exception: ', '');
        _isLoadingData = false;
      });
    }
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }


  Future<void> _submitTask() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedLocation == null) {
      _showSnack('Please select a location', isError: true);
      return;
    }

    if (_selectedOfficeBoy == null) {
      _showSnack('Please select an office boy', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // ✅ Direct description lo, trim karo
      final description = _descriptionController.text.trim();

      await FacultyService.createTask(
        facultyAccountId: widget.user.id,
        officeBoyAccountId: _selectedOfficeBoy['id'],
        locationId: _selectedLocation['id'],
        description: description,
      );

      if (!mounted) return;
      _showSnack('Task assigned successfully!', isError: false);
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      setState(() => _isSubmitting = false);
      _showSnack(
        e.toString().replaceAll('Exception: ', ''),
        isError: true,
      );
    }
  }

// Future<void> _submitTask() async {
//     if (!_formKey.currentState!.validate()) return;

//     if (_selectedLocation == null) {
//       _showSnack('Please select a location', isError: true);
//       return;
//     }

//     if (_selectedOfficeBoy == null) {
//       _showSnack('Please select an office boy', isError: true);
//       return;
//     }

//     setState(() => _isSubmitting = true);

//     try {
//       // ✅ Combine title + description into one description field
//       final fullDescription = _descriptionController.text.trim();

//       // ✅ Convert IDs properly
//       // final facultyId = int.parse(widget.user.id);  // String to int
//       final officeBoyId = _selectedOfficeBoy['id'] is int 
//           ? _selectedOfficeBoy['id'] 
//           : int.parse(_selectedOfficeBoy['id'].toString());
//       final locationId = _selectedLocation['id'] is int 
//           ? _selectedLocation['id'] 
//           : int.parse(_selectedLocation['id'].toString());

//       await FacultyService.createTask(
//         facultyAccountId: widget.user.id,
//         officeBoyAccountId: officeBoyId,
//         locationId: locationId,
//         description: fullDescription,
//       );

//       if (!mounted) return;
//       _showSnack('Task assigned successfully!', isError: false);
//       await Future.delayed(const Duration(milliseconds: 800));
//       if (!mounted) return;
//       Navigator.pop(context);
//     } catch (e) {
//       setState(() => _isSubmitting = false);
//       _showSnack(
//         e.toString().replaceAll('Exception: ', ''),
//         isError: true,
//       );
//     }
//   }

  void _showSnack(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    final filtered = parts
        .where((p) => !['dr.', 'prof.', 'mr.', 'ms.', 'mrs.']
            .contains(p.toLowerCase()))
        .toList();
    if (filtered.isEmpty) return name[0].toUpperCase();
    if (filtered.length == 1) return filtered[0][0].toUpperCase();
    return (filtered[0][0] + filtered[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F4),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLoadingData
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primary),
                  )
                : _loadError != null
                    ? _buildLoadError()
                    : Form(
                        key: _formKey,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ── Task Details ──
                              _sectionCard(
                                title: 'Task Details',
                                icon: Icons.task_alt_rounded,
                                children: [
                                  // _buildLabel('Task Title'),   yeh uper aik text fild hai jo main ny remove krty hain filhal yeh Task title ky name sy hai
                                  // const SizedBox(height: 8),
                                  // _buildTextInput(
                                  //   controller: _titleController,
                                  //   hint: 'e.g. Clean Room 301',
                                  //   maxLines: 1,
                                  //   validator: (v) => v == null || v.isEmpty
                                  //       ? 'Please enter a task title'
                                  //       : null,
                                  // ),
                                  const SizedBox(height: 16),
                                  _buildLabel('Task Description'),
                                  const SizedBox(height: 8),
                                  _buildTextInput(
                                    controller: _descriptionController,
                                    hint:
                                        'Enter detailed task instructions...',
                                    maxLines: 4,
                                    validator: (v) => v == null || v.isEmpty
                                        ? 'Please enter a description'
                                        : null,
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),

                              // ── Assignment Criteria ──
                              _sectionCard(
                                title: 'Assignment Criteria',
                                icon: Icons.tune_rounded,
                                children: [
                                  _buildLabel('Select Time'),
                                  const SizedBox(height: 8),
                                  _buildTimePicker(),
                                  const SizedBox(height: 16),
                                  _buildLabel('Select Location'),
                                  const SizedBox(height: 8),
                                  _buildLocationDropdown(),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Locations are predefined by the system',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textGrey,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),

                              // ── Assign To ──
                              _sectionCard(
                                title: 'Assign To',
                                icon: Icons.person_pin_rounded,
                                children: [
                                  _buildLabel('Staff / Office Boy'),
                                  const SizedBox(height: 8),
                                  _buildOfficeBoyDropdown(),
                                ],
                              ),

                              const SizedBox(height: 28),

                              // ── Buttons ──
                              Row(
                                children: [
                                  // Cancel
                                  Expanded(
                                    child: SizedBox(
                                      height: 50,
                                      child: OutlinedButton(
                                        onPressed: _isSubmitting
                                            ? null
                                            : () => Navigator.pop(context),
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(
                                            color: AppColors.primary,
                                            width: 1.5,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: const Text(
                                          'Cancel',
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  // Assign Task
                                  Expanded(
                                    flex: 2,
                                    child: SizedBox(
                                      height: 50,
                                      child: ElevatedButton(
                                        onPressed: _isSubmitting
                                            ? null
                                            : _submitTask,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          foregroundColor: Colors.white,
                                          disabledBackgroundColor:
                                              AppColors.primary
                                                  .withOpacity(0.6),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          elevation: 2,
                                        ),
                                        child: _isSubmitting
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                  color: Colors.white,
                                                  strokeWidth: 2.5,
                                                ),
                                              )
                                            : const Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Icon(Icons.send_rounded,
                                                      size: 18),
                                                  SizedBox(width: 8),
                                                  Text(
                                                    'Assign Task',
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  // ── Header ──────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'Assign Task',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.assignment_outlined,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  // ── Section Card wrapper ─────────────────────────────
  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section title row
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  // ── Label ────────────────────────────────────────────
  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textDark,
      ),
    );
  }

  // ── Text Input ───────────────────────────────────────
  Widget _buildTextInput({
    required TextEditingController controller,
    required String hint,
    required int maxLines,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      style: const TextStyle(fontSize: 14, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            const TextStyle(color: AppColors.textGrey, fontSize: 13),
        filled: true,
        fillColor: const Color(0xFFF8FAF9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.error, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }

  // ── Time Picker ──────────────────────────────────────
  Widget _buildTimePicker() {
    return GestureDetector(
      onTap: _pickTime,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAF9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.access_time_rounded,
              color: AppColors.textGrey,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _selectedTime != null
                    ? _selectedTime!.format(context)
                    : 'Select time',
                style: TextStyle(
                  fontSize: 14,
                  color: _selectedTime != null
                      ? AppColors.textDark
                      : AppColors.textGrey,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.textGrey,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  // ── Location Dropdown ────────────────────────────────
  Widget _buildLocationDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<dynamic>(
          value: _selectedLocation,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.textGrey,
          ),
          hint: const Text(
            'Choose location...',
            style: TextStyle(color: AppColors.textGrey, fontSize: 14),
          ),
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
          items: _locations.map((loc) {
            return DropdownMenuItem<dynamic>(
              value: loc,
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: AppColors.primary,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    loc['name'] as String,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (value) {
            setState(() => _selectedLocation = value);
          },
        ),
      ),
    );
  }

  // ── OfficeBoy Dropdown ───────────────────────────────
  Widget _buildOfficeBoyDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<dynamic>(
          value: _selectedOfficeBoy,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.textGrey,
          ),
          hint: const Text(
            'Choose office boy...',
            style: TextStyle(color: AppColors.textGrey, fontSize: 14),
          ),
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
          items: _officeBoys.map((ob) {
            final name = ob['name'] as String;
            return DropdownMenuItem<dynamic>(
              value: ob,
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Center(
                      child: Text(
                        _initials(name),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (value) {
            setState(() => _selectedOfficeBoy = value);
          },
        ),
      ),
    );
  }

  // ── Load Error ───────────────────────────────────────
  Widget _buildLoadError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 60,
              color: AppColors.textGrey,
            ),
            const SizedBox(height: 16),
            Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textGrey,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadDropdownData,
              icon:
                  const Icon(Icons.refresh_rounded, color: Colors.white),
              label: const Text(
                'Retry',
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}