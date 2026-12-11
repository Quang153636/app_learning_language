class CameraDetectionPreview {
  const CameraDetectionPreview({
    required this.id,
    required this.label,
    required this.confidence,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final String id;
  final String label;
  final int confidence;
  final double left;
  final double top;
  final double width;
  final double height;
}

abstract final class CameraPreviewFixtures {
  static const imageAsset = 'assets/images/camera_preview_temporary.png';

  static const english = <CameraDetectionPreview>[
    CameraDetectionPreview(
      id: 'cup',
      label: 'Cup (Cái cốc)',
      confidence: 96,
      left: .05,
      top: .56,
      width: .34,
      height: .29,
    ),
    CameraDetectionPreview(
      id: 'laptop',
      label: 'Laptop',
      confidence: 94,
      left: .32,
      top: .04,
      width: .65,
      height: .47,
    ),
    CameraDetectionPreview(
      id: 'notebook',
      label: 'Notebook',
      confidence: 89,
      left: .50,
      top: .58,
      width: .45,
      height: .35,
    ),
  ];

  static const chinese = <CameraDetectionPreview>[
    CameraDetectionPreview(
      id: 'cup',
      label: '咖啡杯',
      confidence: 96,
      left: .05,
      top: .56,
      width: .34,
      height: .29,
    ),
    CameraDetectionPreview(
      id: 'laptop',
      label: '电脑',
      confidence: 94,
      left: .32,
      top: .04,
      width: .65,
      height: .47,
    ),
    CameraDetectionPreview(
      id: 'notebook',
      label: '笔记本',
      confidence: 89,
      left: .50,
      top: .58,
      width: .45,
      height: .35,
    ),
  ];
}
