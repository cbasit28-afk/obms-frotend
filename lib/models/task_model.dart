class TaskModel {
  final int taskId;
  final String description;
  final String location;
  final String? assignedBy;   // used in OfficeBoy view
  final String? assignedTo;   // used in Faculty view
  final String? faculty;      // used in Supervisor view
  final String? officeBoy;    // used in Supervisor view
  final String status;
  final String taskTime;
  final int? rating;
  final String? remarks;

  TaskModel({
    required this.taskId,
    required this.description,
    required this.location,
    this.assignedBy,
    this.assignedTo,
    this.faculty,
    this.officeBoy,
    required this.status,
    required this.taskTime,
    this.rating,
    this.remarks,
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      taskId:      json['taskId'],
      description: json['description'],
      location:    json['location'],
      assignedBy:  json['assignedBy'],
      assignedTo:  json['assignedTo'],
      faculty:     json['faculty'],
      officeBoy:   json['officeBoy'],
      status:      json['status'],
      taskTime:    json['taskTime'],
      rating:      json['rating'],
      remarks:     json['remarks'],
    );
  }
}