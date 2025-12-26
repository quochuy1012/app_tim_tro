import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models/room_model.dart';

class CompareRoomsPage extends StatefulWidget {
  final List<Room> rooms;

  const CompareRoomsPage({super.key, required this.rooms});

  @override
  State<CompareRoomsPage> createState() => _CompareRoomsPageState();
}

class _CompareRoomsPageState extends State<CompareRoomsPage> {
  @override
  Widget build(BuildContext context) {
    if (widget.rooms.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('So Sánh Phòng'),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text('Chưa có phòng nào để so sánh'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('So Sánh ${widget.rooms.length} Phòng'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header với ảnh phòng
            _buildHeader(),
            // Bảng so sánh
            _buildComparisonTable(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: widget.rooms.length,
        itemBuilder: (context, index) {
          final room = widget.rooms[index];
          return Container(
            width: 200,
            margin: const EdgeInsets.only(right: 12),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: room.images.isNotEmpty
                      ? Image.network(
                          room.images.first,
                          width: 200,
                          height: 120,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 200,
                              height: 120,
                              color: Colors.grey.shade300,
                              child: const Icon(Icons.image, size: 50),
                            );
                          },
                        )
                      : Container(
                          width: 200,
                          height: 120,
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.image, size: 50),
                        ),
                ),
                const SizedBox(height: 8),
                Text(
                  room.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildComparisonTable() {
    final priceFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildComparisonRow(
            'Giá thuê',
            widget.rooms.map((r) => priceFormat.format(r.price)).toList(),
            highlightBest: true,
            isPrice: true,
          ),
          _buildComparisonRow(
            'Diện tích',
            widget.rooms.map((r) => '${r.area} m²').toList(),
            highlightBest: true,
          ),
          _buildComparisonRow(
            'Địa chỉ',
            widget.rooms
                .map((r) => '${r.address}, ${r.district}')
                .toList(),
          ),
          _buildComparisonRow(
            'Đánh giá',
            widget.rooms
                .map((r) =>
                    '${r.averageRating.toStringAsFixed(1)} ⭐ (${r.reviewCount})')
                .toList(),
            highlightBest: true,
          ),
          _buildComparisonRow(
            'Lượt xem',
            widget.rooms.map((r) => '${r.viewCount}').toList(),
            highlightBest: true,
          ),
          _buildComparisonRow(
            'Tiện ích',
            widget.rooms.map((r) => '${r.amenities.length} tiện ích').toList(),
            highlightBest: true,
          ),
          _buildAmenitiesComparison(),
        ],
      ),
    );
  }

  Widget _buildComparisonRow(
    String label,
    List<String> values, {
    bool highlightBest = false,
    bool isPrice = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(
              widget.rooms.length,
              (index) => Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  margin: EdgeInsets.only(
                    right: index < widget.rooms.length - 1 ? 8 : 0,
                  ),
                  decoration: BoxDecoration(
                    color: highlightBest && _isBestValue(index, values, isPrice)
                        ? Colors.green.shade50
                        : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: highlightBest &&
                              _isBestValue(index, values, isPrice)
                          ? Colors.green
                          : Colors.grey.shade300,
                    ),
                  ),
                  child: Text(
                    values[index],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: highlightBest &&
                              _isBestValue(index, values, isPrice)
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: highlightBest &&
                              _isBestValue(index, values, isPrice)
                          ? Colors.green.shade700
                          : Colors.black,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isBestValue(int index, List<String> values, bool isPrice) {
    if (isPrice) {
      // Giá thấp nhất là tốt nhất
      final prices = widget.rooms.map((r) => r.price).toList();
      return prices[index] == prices.reduce((a, b) => a < b ? a : b);
    } else {
      // Giá trị cao nhất là tốt nhất
      final nums = widget.rooms.map((r) {
        if (values[index].contains('m²')) return r.area;
        if (values[index].contains('⭐')) return r.averageRating;
        if (values[index].contains('tiện ích')) return r.amenities.length.toDouble();
        return r.viewCount.toDouble();
      }).toList();
      return nums[index] == nums.reduce((a, b) => a > b ? a : b);
    }
  }

  Widget _buildAmenitiesComparison() {
    // Lấy tất cả tiện ích unique
    final allAmenities = <String>{};
    for (var room in widget.rooms) {
      allAmenities.addAll(room.amenities);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tiện ích chi tiết',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...allAmenities.map((amenity) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      amenity,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  ...widget.rooms.map((room) {
                    final hasAmenity = room.amenities.contains(amenity);
                    return Expanded(
                      child: Center(
                        child: Icon(
                          hasAmenity ? Icons.check_circle : Icons.cancel,
                          color: hasAmenity ? Colors.green : Colors.grey,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

