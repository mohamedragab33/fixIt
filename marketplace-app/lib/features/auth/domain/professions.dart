/// Available worker profession options — must exactly match the backend ServiceCategory enum.
class Profession {
  const Profession({required this.displayName, required this.apiValue, required this.icon});
  final String displayName;
  final String apiValue;
  final String icon;
}

class Professions {
  Professions._();

  static const all = [
    Profession(displayName: 'Plumber',          apiValue: 'PLUMBER',          icon: '🔧'),
    Profession(displayName: 'Electrician',       apiValue: 'ELECTRICIAN',      icon: '⚡'),
    Profession(displayName: 'Carpenter',         apiValue: 'CARPENTER',        icon: '🪵'),
    Profession(displayName: 'Painter',           apiValue: 'PAINTER',          icon: '🎨'),
    Profession(displayName: 'HVAC Technician',   apiValue: 'HVAC_TECHNICIAN',  icon: '❄️'),
    Profession(displayName: 'General Handyman',  apiValue: 'GENERAL_HANDYMAN', icon: '🛠️'),
  ];
}
