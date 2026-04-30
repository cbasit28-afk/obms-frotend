import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../services/supervisor_service.dart';


class ViewFloorsScreen extends StatefulWidget {
  const ViewFloorsScreen({super.key});


  @override
  State<ViewFloorsScreen> createState() => _ViewFloorsScreenState();
}


class _ViewFloorsScreenState extends State<ViewFloorsScreen> {
  List<dynamic> _floors = [];
  bool _isLoading = true;
  String? _error;


  // ✅ Floor ID -> offices map (loaded on expand)
  final Map<int, List<dynamic>> _officesMap = {};
  final Map<int, bool> _loadingOffices = {};
  int? _expandedIndex;


  @override
  void initState() {
    super.initState();
    _loadFloors();
    
  }



  Future<void> _loadFloors() async {
    try {
      setState(() { _isLoading = true; _error = null; });
      final data = await SupervisorService.getFloors();
      setState(() {
        _floors = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }


  // ✅ Floor expand hone pe offices fetch karo
  Future<void> _loadOffices(int floorId) async {
    if (_officesMap.containsKey(floorId)) return; // already loaded


    setState(() { _loadingOffices[floorId] = true; });
    try {
      final offices = await SupervisorService.getOfficesByFloor(floorId);
      setState(() {
        _officesMap[floorId] = offices;
        _loadingOffices[floorId] = false;
      });
    } catch (e) {
      setState(() {
        _officesMap[floorId] = [];
        _loadingOffices[floorId] = false;
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F4),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _error != null
                    ? _buildError()
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _loadFloors,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                          itemCount: _floors.length,
                          itemBuilder: (context, index) => _buildFloorCard(index),
                        ),
                      ),
          ),
        ],
      ),
    );
  }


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
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'View Floors & Offices',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.home_work_outlined, color: Colors.white, size: 20),
          ),
        ],
      ),
    );
  }


  Widget _buildFloorCard(int index) {
    final floor = _floors[index];


    // ✅ floorNumber directly string use karo — no conversion needed
    final String floorName = floor['floorNumber']?.toString() ?? 'Floor $index';
    final int floorId = floor['floorId'] is int
        ? floor['floorId']
        : int.tryParse(floor['floorId'].toString()) ?? index;


    final isExpanded = _expandedIndex == index;
    final offices = _officesMap[floorId] ?? [];
    final isLoadingOffices = _loadingOffices[floorId] ?? false;


    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          // Floor header
          GestureDetector(
            onTap: () {
              setState(() {
                if (_expandedIndex == index) {
                  _expandedIndex = null;
                } else {
                  _expandedIndex = index;
                  _loadOffices(floorId); // ✅ offices fetch karo
                }
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: isExpanded
                    ? const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16))
                    : BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    width: 4, height: 40,
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          floorName, // ✅ directly string
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textDark),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isExpanded && !isLoadingOffices
                              ? '${offices.length} offices'
                              : 'Tap to view offices',
                          style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textGrey, size: 24,
                  ),
                ],
              ),
            ),
          ),


          // Offices list
          if (isExpanded)
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAF9),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Column(
                children: [
                  const Divider(height: 1, color: AppColors.border),
                  if (isLoadingOffices)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                  else if (offices.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No offices on this floor',
                          style: TextStyle(fontSize: 12, color: AppColors.textGrey)),
                    )
                  else
                   ...offices.map((office) => _buildOfficeTile(office['officeName']?.toString() ?? 'Office')),
                ],
              ),
            ),
        ],
      ),
    );
  }


  Widget _buildOfficeTile(String name) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.meeting_room_outlined, size: 16, color: AppColors.primary),
          const SizedBox(width: 10),
          Text(name,
              style: const TextStyle(fontSize: 13, color: AppColors.textDark, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }


  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 60, color: AppColors.textGrey),
            const SizedBox(height: 16),
            Text(_error!, textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textGrey, fontSize: 14)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadFloors,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              label: const Text('Retry', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}



