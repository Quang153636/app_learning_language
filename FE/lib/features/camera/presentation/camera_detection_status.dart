String cameraDetectionStatus(String status, String? failureCode) {
  return switch (status) {
    'DETECTED' || 'SELECTED' => 'Chọn vật thể để tạo từ vựng.',
    'NO_RESULT' => 'Không có vật thể phù hợp trong ảnh.',
    'FAILED' when failureCode == 'OUTCOME_UNKNOWN' =>
      'Kết quả nhận diện chưa xác định; dừng thao tác.',
    'FAILED' when failureCode == 'DEVELOPMENT_FIXTURE_UNAVAILABLE' => 'Ảnh chưa đăng ký trong fixture local. Hãy chọn Ảnh mẫu local để kiểm thử nhận diện.',
    'FAILED' => 'Nhận diện thất bại: ${failureCode ?? 'không rõ'}.',
    _ => 'Yêu cầu ảnh không còn hiệu lực.',
  };
}

bool cameraShouldCaptureNewImage(
  String? status,
  String? failureCode,
  bool hardStop,
) {
  return status == null ||
      status != 'FAILED' ||
      hardStop ||
      failureCode == 'DEVELOPMENT_FIXTURE_UNAVAILABLE';
}
