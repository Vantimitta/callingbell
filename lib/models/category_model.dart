class CategoryModel {
  final int categoryId;
  final String name;
  final String imageurl;
  final bool isactive;
  final int sequence;
  final int showuiorder;

  CategoryModel({
    required this.categoryId,
    required this.name,
    required this.imageurl,
    required this.isactive,
    required this.sequence,
    required this.showuiorder,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      categoryId: json['categoryId'],
      name: json['name'],
      imageurl: json['imageurl'],
      isactive: json['isactive'],
      sequence: json['sequence'],
      showuiorder: json['showuiorder'],
    );
  }
}
