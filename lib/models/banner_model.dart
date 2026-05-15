class BannerModel {
  final String bannerimageurl;
  final int sequence;

  BannerModel({required this.bannerimageurl, required this.sequence});

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    return BannerModel(
      bannerimageurl: json['bannerimageurl'],
      sequence: json['sequence'],
    );
  }
}
