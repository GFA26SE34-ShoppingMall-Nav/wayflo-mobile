import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';

class ChatMessage {
  final bool isUser;
  final String text;
  final String time;
  final FacilityCardData? facilityData;
  final List<StoreCardData>? storeCards;
  final List<String>? relatedQuestions;

  const ChatMessage({
    required this.isUser,
    required this.text,
    required this.time,
    this.facilityData,
    this.storeCards,
    this.relatedQuestions,
  });
}

class FacilityCardData {
  final String title;
  final String floorBadge;
  final List<String> tags;

  const FacilityCardData({
    required this.title,
    required this.floorBadge,
    required this.tags,
  });
}

class StoreCardData {
  final String name;
  final double rating;
  final String location;
  final String priceRange;
  final String? discountBadge;
  final String? tagBadge;
  final String imageUrl;

  const StoreCardData({
    required this.name,
    required this.rating,
    required this.location,
    required this.priceRange,
    this.discountBadge,
    this.tagBadge,
    required this.imageUrl,
  });
}

class AiAssistantPage extends StatefulWidget {
  const AiAssistantPage({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends State<AiAssistantPage> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleSendText([String? query]) {
    final text = (query ?? _textController.text).trim();
    if (text.isEmpty) return;

    if (query == null) {
      _textController.clear();
    }

    final nowStr = '${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}';

    setState(() {
      _messages.add(ChatMessage(
        isUser: true,
        text: text,
        time: nowStr,
      ));
    });

    _scrollToBottom();

    // Generate sample bot response based on query keywords
    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;

      if (text.toLowerCase().contains('vệ sinh') || text.toLowerCase().contains('wc')) {
        setState(() {
          _messages.add(ChatMessage(
            isUser: false,
            text: 'Nhà vệ sinh gần nhất là WC Khu B - Tầng L1.',
            time: nowStr,
            facilityData: const FacilityCardData(
              title: 'Khu vệ sinh Khu B',
              floorBadge: 'Tầng L1',
              tags: [
                'Xe lăn / NKT',
                'Phòng thay tã em bé',
                'Vòi rửa tự động',
              ],
            ),
            relatedQuestions: const [
              'Có phòng thay tã không?',
              'WC ở Tầng L2 ở đâu?',
            ],
          ));
        });
      } else if (text.toLowerCase().contains('lẩu') || text.toLowerCase().contains('ăn') || text.toLowerCase().contains('ưu đãi')) {
        setState(() {
          _messages.add(ChatMessage(
            isUser: false,
            text: 'Tầng L3 hiện có 2 quán lẩu còn bàn sẵn và đang có chương trình ưu đãi dành cho nhóm 4 người:',
            time: nowStr,
            storeCards: const [
              StoreCardData(
                name: 'Kichi Kichi',
                rating: 4.8,
                location: 'Tầng L3 - Gian L3-24 (Cạnh rạp CGV)',
                priceRange: '150k - 250k/người',
                discountBadge: 'Buffet trưa giảm 20% - Đến 14:00',
                tagBadge: 'Còn bàn 4 người',
                imageUrl: 'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=400&q=80',
              ),
              StoreCardData(
                name: 'Manwah Taiwanese Hotpot',
                rating: 4.9,
                location: 'Tầng L3 - Gian L3-08 (Gần thang máy)',
                priceRange: '250k - 350k/người',
                tagBadge: 'Có ghế trẻ em',
                discountBadge: 'Có ghế trẻ em & phòng riêng',
                imageUrl: 'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=400&q=80',
              ),
            ],
            relatedQuestions: const [
              'Quán nào có phòng riêng?',
              'Có quán nào ở tầng 1?',
            ],
          ));
        });
      } else {
        setState(() {
          _messages.add(ChatMessage(
            isUser: false,
            text: 'Dạ, tôi có thể hỗ trợ bạn tìm vị trí gian hàng, tiện ích toà nhà hoặc chương trình ưu đãi tại Vincom Center B!',
            time: nowStr,
            relatedQuestions: const [
              'Nhà vệ sinh gần nhất ở đâu?',
              'Quán lẩu ở tầng nào?',
              'Ưu đãi ẩm thực & mua sắm',
            ],
          ));
        });
      }

      _scrollToBottom();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F172A)),
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Trợ lý WayFlo',
                  style: TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(radius: 3, backgroundColor: Color(0xFF0284C7)),
                      SizedBox(width: 4),
                      Text(
                        'Trực tuyến',
                        style: TextStyle(
                          color: Color(0xFF0284C7),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Text(
              'Vincom Center B • Tầng L1',
              style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded, color: Color(0xFF475569)),
            onPressed: () => AppTopNotification.showInfo(context, 'Lịch sử trò chuyện'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF075BDE),
              child: const Icon(Icons.person_rounded, size: 18, color: Colors.white),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _messages.isEmpty ? _buildEmptyState() : _buildChatList(),
            ),
            _buildBottomInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        children: [
          const SizedBox(height: 10),

          // Robot Avatar Container
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF4FF),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.smart_toy_rounded,
              color: Color(0xFF075BDE),
              size: 38,
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Chào bạn, mình có thể giúp gì?',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Hỏi vị trí gian hàng, tầng lầu, tiện ích (WC, trạm sạc, thang máy) và ưu đãi đang diễn ra.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 13,
              height: 1.45,
            ),
          ),

          const SizedBox(height: 28),

          // Section Header
          Row(
            children: const [
              Text(
                'GỢI Ý CÂU HỎI NHANH',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              Spacer(),
              Text(
                'Chạm để hỏi',
                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Keep cards readable on narrow screens and with large text.
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1);
              final columns = constraints.maxWidth >= 350 && textScale <= 1.2 ? 2 : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: columns == 1 ? 3.15 : 1.45,
                children: [
              _buildQuickCard(
                icon: Icons.wc_rounded,
                iconBgColor: const Color(0xFFEEF4FF),
                iconColor: const Color(0xFF075BDE),
                text: 'Nhà vệ sinh gần nhất ở đâu?',
                onTap: () => _handleSendText('Nhà vệ sinh gần nhất ở đâu?'),
              ),
              _buildQuickCard(
                icon: Icons.ramen_dining_rounded,
                iconBgColor: const Color(0xFFEEF4FF),
                iconColor: const Color(0xFF075BDE),
                text: 'Quán lẩu ở tầng nào?',
                onTap: () => _handleSendText('Nhóm 4 người muốn ăn lẩu, chỗ nào đang có ưu đãi không?'),
              ),
              _buildQuickCard(
                icon: Icons.electric_bolt_rounded,
                iconBgColor: const Color(0xFFEEF4FF),
                iconColor: const Color(0xFF075BDE),
                text: 'Trạm sạc pin điện thoại',
                onTap: () => _handleSendText('Trạm sạc pin điện thoại ở đâu?'),
              ),
              _buildQuickCard(
                icon: Icons.local_offer_outlined,
                iconBgColor: const Color(0xFFEEF4FF),
                iconColor: const Color(0xFF075BDE),
                text: 'Ưu đãi ẩm thực & mua sắm',
                onTap: () => _handleSendText('Cho tôi xem các ưu đãi ẩm thực & mua sắm đang diễn ra'),
              ),
              _buildQuickCard(
                icon: Icons.local_parking_rounded,
                iconBgColor: const Color(0xFFEEF4FF),
                iconColor: const Color(0xFF075BDE),
                text: 'Bãi đỗ xe ô tô / xe máy',
                onTap: () => _handleSendText('Lối vào bãi đỗ xe ô tô / xe máy ở đâu?'),
              ),
              _buildQuickCard(
                icon: Icons.child_care_rounded,
                iconBgColor: const Color(0xFFEEF4FF),
                iconColor: const Color(0xFF075BDE),
                text: 'Khu vui chơi trẻ em',
                onTap: () => _handleSendText('Khu vui chơi trẻ em nằm ở tầng mấy?'),
              ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQuickCard({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String text,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF1F5F9)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x060F172A),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              Text(
                text,
                maxLines: 3,
                overflow: TextOverflow.fade,
                style: const TextStyle(
                  color: Color(0xFF1E293B),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        return _buildMessageItem(message);
      },
    );
  }

  Widget _buildMessageItem(ChatMessage message) {
    if (message.isUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFF155BDF),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    message.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        message.time,
                        style: const TextStyle(
                          color: Color(0xFFBFD3FF),
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.done_all_rounded, size: 12, color: Color(0xFFBFD3FF)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Bot message
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: Color(0xFFEEF4FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.smart_toy_rounded,
                  color: Color(0xFF075BDE),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Text(
                          'WayFlo AI',
                          style: TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(width: 6),
                        Text(
                          '• Vừa xong',
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        message.text,
                        style: const TextStyle(
                          color: Color(0xFF1E293B),
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Facility Card
          if (message.facilityData case final facility?) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 44),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x060F172A),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F2FE),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.wc_rounded,
                            color: Color(0xFF0284C7),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                facility.title,
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEEF4FF),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  facility.floorBadge,
                                  style: const TextStyle(
                                    color: Color(0xFF075BDE),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: facility.tags.map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            tag,
                            style: const TextStyle(
                              color: Color(0xFF334155),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Store Cards List
          if (message.storeCards case final stores?) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 44),
              child: Column(
                children: stores.map((store) => _buildStoreCard(store)).toList(),
              ),
            ),
          ],

          // Related Questions Chips
          if (message.relatedQuestions case final questions?) ...[
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.only(left: 44),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'GỢI Ý TIẾP THEO',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: questions.map((q) {
                      return InkWell(
                        onTap: () => _handleSendText(q.replaceAll(RegExp(r'^[^\w\s]+'), '').trim()),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Text(
                            q,
                            style: const TextStyle(
                              color: Color(0xFF075BDE),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStoreCard(StoreCardData store) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (store.discountBadge != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                store.discountBadge!,
                style: const TextStyle(
                  color: Color(0xFF0284C7),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  store.imageUrl,
                  width: 58,
                  height: 58,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 58,
                    height: 58,
                    color: const Color(0xFFEEF4FF),
                    child: const Icon(Icons.restaurant_rounded, color: Color(0xFF075BDE)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            store.name,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Icon(Icons.star_rounded, size: 15, color: Color(0xFFFFB800)),
                        const SizedBox(width: 2),
                        Text(
                          '${store.rating}',
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      store.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF64748B), fontSize: 11.5),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            store.priceRange,
                            style: const TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (store.tagBadge != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF4FF),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              store.tagBadge!,
                              style: const TextStyle(
                                color: Color(0xFF075BDE),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton.icon(
              onPressed: () => AppTopNotification.showInfo(context, 'Xem chi tiết gian hàng ${store.name}'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEEF4FF),
                foregroundColor: const Color(0xFF075BDE),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.info_outline_rounded, size: 16),
              label: const Text(
                'Xem chi tiết quán',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomInputBar() {
    final bottomInset = Navigator.of(context).canPop()
        ? MediaQuery.paddingOf(context).bottom + 10
        : 78 + MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(14, 10, 14, bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE9EDF4))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      onSubmitted: (_) => _handleSendText(),
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 13.5,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Hỏi vị trí gian hàng, tiện ích toà nhà...',
                        hintStyle: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 13,
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.mic_none_rounded, color: Color(0xFF64748B), size: 20),
                    onPressed: () => AppTopNotification.showInfo(context, 'Nhập bằng giọng nói'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: const Color(0xFF155BDF),
            shape: const CircleBorder(),
            elevation: 2,
            shadowColor: const Color(0x44155BDF),
            child: InkWell(
              onTap: _handleSendText,
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
