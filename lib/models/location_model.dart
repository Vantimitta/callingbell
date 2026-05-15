class LocationModel {
  final String locationname;
  final String district;
  final String state;
  final String pincode;
  final String streetName;

  LocationModel({
    required this.locationname,
    required this.district,
    required this.state,
    required this.pincode,
    required this.streetName,
  });

  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      locationname: json['locationname'],
      district: json['district'],
      state: json['state'],
      pincode: json['pincode'],
      streetName: json['streetName'],
    );
  }
}
