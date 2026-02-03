class StaffMember {
  final String id;
  final String name;

  StaffMember({
    required this.id,
    required this.name,
  });
}

class StaffStore {
  static final List<StaffMember> staffList = [
  StaffMember(id: "1", name: "Ayşe"),
  StaffMember(id: "2", name: "Elif"),
];


  static void addStaff(String name) {
    staffList.add(
      StaffMember(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
      ),
    );
  }

  static void removeStaff(String id) {
    staffList.removeWhere((s) => s.id == id);
  }
}
