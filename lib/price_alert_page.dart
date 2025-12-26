import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'services/price_alert_service.dart';
import 'data/vietnam_locations.dart';

class PriceAlertPage extends StatefulWidget {
  const PriceAlertPage({super.key});

  @override
  State<PriceAlertPage> createState() => _PriceAlertPageState();
}

class _PriceAlertPageState extends State<PriceAlertPage> {
  final dbRef = FirebaseDatabase.instance.ref();
  List<PriceAlert> _alerts = [];
  bool _isLoading = true;

  /// Lấy user hiện tại (không cache để đảm bảo đúng user khi đổi tài khoản)
  User? get _currentUser => FirebaseAuth.instance.currentUser;
  bool _isLoadingLocations = true;

  String? _selectedProvince;
  String? _selectedDistrict;
  String? _selectedWard;
  final _streetController = TextEditingController();
  final _minPriceController = TextEditingController();
  final _maxPriceController = TextEditingController();
  final _minAreaController = TextEditingController();
  final _maxAreaController = TextEditingController();
  final List<String> _selectedAmenities = [];

  List<String> _availableDistricts = [];
  List<String> _availableWards = [];
  
  final amenitiesList = [
    'Wi-Fi',
    'Điều hoà',
    'Tủ lạnh',
    'Máy giặt',
    'Nóng lạnh',
    'Thang máy',
    'Chỗ để xe',
    'Bảo vệ',
    'Giường',
    'Tủ quần áo',
    'Bàn học',
    'Bếp',
  ];

  @override
  void initState() {
    super.initState();
    _loadAlerts();
    _loadLocationData();
  }

  @override
  void dispose() {
    _streetController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _minAreaController.dispose();
    _maxAreaController.dispose();
    super.dispose();
  }

  Future<void> _loadLocationData() async {
    await VietnamLocations.loadData();
    if (mounted) {
      setState(() {
        _isLoadingLocations = false;
      });
    }
  }

  Future<void> _loadAlerts() async {
    final userId = _currentUser?.uid;
    if (userId == null) {
      setState(() {
        _alerts = [];
        _isLoading = false;
      });
      return;
    }
    
    setState(() => _isLoading = true);
    final alerts = await PriceAlertService.getUserAlerts(userId);
    setState(() {
      _alerts = alerts;
      _isLoading = false;
    });
  }

  Future<void> _createAlert() async {
    if (_selectedProvince == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn Tỉnh/Thành phố')),
      );
      return;
    }

    final minPrice = _minPriceController.text.trim().isEmpty
        ? null
        : double.tryParse(_minPriceController.text.trim());
    final maxPrice = _maxPriceController.text.trim().isEmpty
        ? null
        : double.tryParse(_maxPriceController.text.trim());
    final minArea = _minAreaController.text.trim().isEmpty
        ? null
        : double.tryParse(_minAreaController.text.trim());
    final maxArea = _maxAreaController.text.trim().isEmpty
        ? null
        : double.tryParse(_maxAreaController.text.trim());

    // Kiểm tra giá hợp lệ
    if (minPrice != null && maxPrice != null && minPrice > maxPrice) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Giá tối thiểu không được lớn hơn giá tối đa'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Kiểm tra diện tích hợp lệ
    if (minArea != null && maxArea != null && minArea > maxArea) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Diện tích tối thiểu không được lớn hơn diện tích tối đa'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Phải có ít nhất 1 tiêu chí
    if (minPrice == null && maxPrice == null && 
        minArea == null && maxArea == null && 
        _selectedDistrict == null && 
        _selectedWard == null &&
        _streetController.text.trim().isEmpty &&
        _selectedAmenities.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập ít nhất 1 tiêu chí (giá, diện tích, địa chỉ, hoặc tiện ích)'),
        ),
      );
      return;
    }

    final userId = _currentUser?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng đăng nhập')),
      );
      return;
    }
    
    final alertId = await PriceAlertService.createAlert(
      userId: userId,
      province: _selectedProvince,
      district: _selectedDistrict,
      ward: _selectedWard,
      street: _streetController.text.trim().isEmpty ? null : _streetController.text.trim(),
      minPrice: minPrice,
      maxPrice: maxPrice,
      minArea: minArea,
      maxArea: maxArea,
      amenities: _selectedAmenities,
    );

    if (alertId != null) {
      // Reset form
      setState(() {
        _selectedProvince = null;
        _selectedDistrict = null;
        _selectedWard = null;
        _streetController.clear();
        _minPriceController.clear();
        _maxPriceController.clear();
        _minAreaController.clear();
        _maxAreaController.clear();
        _selectedAmenities.clear();
        _availableDistricts = [];
        _availableWards = [];
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Đã tạo thông báo giá thành công!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadAlerts();
        Navigator.pop(context);
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Tạo thông báo thất bại'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _buildLocationText(PriceAlert alert) {
    final parts = <String>[];
    if (alert.province != null) parts.add(alert.province!);
    if (alert.district != null) parts.add(alert.district!);
    if (alert.ward != null) parts.add(alert.ward!);
    if (alert.street != null) parts.add(alert.street!);
    return parts.isEmpty ? 'Tất cả' : parts.join(' - ');
  }

  Future<void> _showCreateDialog() async {
    await showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Tạo Thông Báo Giá',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              // Content
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Chọn tỉnh
              DropdownButtonFormField<String>(
                value: _selectedProvince,
                decoration: const InputDecoration(
                  labelText: 'Tỉnh/Thành phố',
                  border: OutlineInputBorder(),
                ),
                items: VietnamLocations.getProvinceNames().map((province) {
                  return DropdownMenuItem(
                    value: province,
                    child: Text(province),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedProvince = value;
                    _selectedDistrict = null;
                    _selectedWard = null;
                    _availableDistricts = VietnamLocations
                        .getDistrictNames(_selectedProvince!)
                        .toList();
                    _availableWards = [];
                  });
                },
              ),
              const SizedBox(height: 16),
              // Chọn quận
              if (_selectedProvince != null)
                DropdownButtonFormField<String>(
                  value: _selectedDistrict,
                  decoration: const InputDecoration(
                    labelText: 'Quận/Huyện (Tùy chọn)',
                    border: OutlineInputBorder(),
                  ),
                  items: _availableDistricts.map((district) {
                    return DropdownMenuItem(
                      value: district,
                      child: Text(district),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedDistrict = value;
                      _selectedWard = null;
                      if (value != null && _selectedProvince != null) {
                        _availableWards = VietnamLocations
                            .getWardNames(_selectedProvince!, value)
                            .toList();
                      } else {
                        _availableWards = [];
                      }
                    });
                  },
                ),
              const SizedBox(height: 16),
              // Chọn phường/xã
              if (_selectedDistrict != null && _availableWards.isNotEmpty)
                DropdownButtonFormField<String>(
                  value: _selectedWard,
                  decoration: const InputDecoration(
                    labelText: 'Phường/Xã (Tùy chọn)',
                    border: OutlineInputBorder(),
                  ),
                  items: _availableWards.map((ward) {
                    return DropdownMenuItem(
                      value: ward,
                      child: Text(ward),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedWard = value;
                    });
                  },
                ),
              if (_selectedDistrict != null && _availableWards.isNotEmpty)
                const SizedBox(height: 16),
              // Đường
              TextField(
                controller: _streetController,
                decoration: const InputDecoration(
                  labelText: 'Đường (Tùy chọn)',
                  hintText: 'Ví dụ: Nguyễn Văn A, Lê Lợi...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              // Giá tối thiểu
              TextField(
                controller: _minPriceController,
                decoration: const InputDecoration(
                  labelText: 'Giá tối thiểu (₫) - Tùy chọn',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              // Giá tối đa
              TextField(
                controller: _maxPriceController,
                decoration: const InputDecoration(
                  labelText: 'Giá tối đa (₫) - Tùy chọn',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              // Diện tích tối thiểu
              TextField(
                controller: _minAreaController,
                decoration: const InputDecoration(
                  labelText: 'Diện tích tối thiểu (m²) - Tùy chọn',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              // Diện tích tối đa
              TextField(
                controller: _maxAreaController,
                decoration: const InputDecoration(
                  labelText: 'Diện tích tối đa (m²) - Tùy chọn',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              // Tiện ích
              const Text(
                'Tiện ích (Tùy chọn):',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: amenitiesList.map((amenity) {
                  return FilterChip(
                    label: Text(amenity),
                    selected: _selectedAmenities.contains(amenity),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedAmenities.add(amenity);
                        } else {
                          _selectedAmenities.remove(amenity);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],
          ),
                ),
              ),
              // Actions
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Colors.grey[300]!),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Hủy'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _createAlert,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Tạo'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông Báo Giá'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Info card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: Colors.blue.shade50,
                  child: Column(
                    children: [
                      const Icon(Icons.notifications_active, size: 48),
                      const SizedBox(height: 8),
                      const Text(
                        'Nhận thông báo khi có phòng mới phù hợp',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
                // Alerts list
                Expanded(
                  child: _alerts.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.notifications_off,
                                  size: 64, color: Colors.grey),
                              const SizedBox(height: 16),
                              const Text(
                                'Chưa có thông báo nào',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _alerts.length,
                          itemBuilder: (context, index) {
                            final alert = _alerts[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                leading: const Icon(Icons.notifications,
                                    color: Colors.blue),
                                title: Text(
                                  _buildLocationText(alert),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (alert.minPrice != null || alert.maxPrice != null)
                                      Text(
                                        'Giá: ${alert.minPrice != null ? "${alert.minPrice!.toStringAsFixed(0)}₫" : ""}${alert.minPrice != null && alert.maxPrice != null ? " - " : ""}${alert.maxPrice != null ? "${alert.maxPrice!.toStringAsFixed(0)}₫" : ""}',
                                      ),
                                    if (alert.minArea != null || alert.maxArea != null)
                                      Text(
                                        'Diện tích: ${alert.minArea != null ? "${alert.minArea} m²" : ""}${alert.minArea != null && alert.maxArea != null ? " - " : ""}${alert.maxArea != null ? "${alert.maxArea} m²" : ""}',
                                      ),
                                    if (alert.amenities.isNotEmpty)
                                      Text(
                                        'Tiện ích: ${alert.amenities.join(", ")}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                  ],
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () async {
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Xóa thông báo'),
                                        content: const Text(
                                          'Bạn có chắc muốn xóa thông báo này?',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, false),
                                            child: const Text('Hủy'),
                                          ),
                                          ElevatedButton(
                                            onPressed: () =>
                                                Navigator.pop(context, true),
                                            child: const Text('Xóa'),
                                          ),
                                        ],
                                      ),
                                    );

                                    if (confirmed == true) {
                                      await PriceAlertService.deleteAlert(
                                        alert.id,
                                      );
                                      _loadAlerts();
                                    }
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoadingLocations ? null : _showCreateDialog,
        icon: const Icon(Icons.add),
        label: const Text('Tạo Thông Báo'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
    );
  }
}

