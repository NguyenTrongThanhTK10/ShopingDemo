class DemoLiveSession {
  const DemoLiveSession({
    required this.id,
    required this.shopName,
    required this.title,
    required this.productIds,
    required this.talkingPoints,
    this.coverAsset,
  });

  final String id;
  final String shopName;
  final String title;
  final List<String> productIds;
  final List<String> talkingPoints;
  final String? coverAsset;
}

const demoLiveSessions = <DemoLiveSession>[
  DemoLiveSession(
    id: 'melo-studio',
    shopName: 'Melo Studio',
    coverAsset: 'assets/live/melo-studio.jpg',
    title: 'Góc công nghệ: nghe nhạc và làm việc',
    productIds: ['earbuds', 'keyboard', 'camera'],
    talkingPoints: [
      'Melo Studio: Chào mọi người! Mình bắt đầu với Melo Air nhé.',
      'Melo Studio: Muốn xem kỹ mẫu nào thì nhắn mình nha.',
    ],
  ),
  DemoLiveSession(
    id: 'mori-beauty',
    shopName: 'Mori Beauty',
    coverAsset: 'assets/live/mori-beauty.jpg',
    title: 'Chăm da và chọn màu son mỗi ngày',
    productIds: ['serum', 'lip-tint'],
    talkingPoints: [
      'Mori Beauty: Mình thử serum cấp ẩm trước nhé.',
      'Mori Beauty: Mọi người muốn xem màu son nào?',
    ],
  ),
  DemoLiveSession(
    id: 'serein-wear',
    shopName: 'Serein Wear',
    coverAsset: 'assets/live/serein-wear.jpg',
    title: 'Phối đồ đơn giản cho cuối tuần',
    productIds: ['linen-shirt', 'sneakers'],
    talkingPoints: [
      'Serein Wear: Thử phối áo linen cùng đôi giày yêu thích.',
      'Serein Wear: Chọn phân loại phù hợp trước khi thêm giỏ.',
    ],
  ),
];
