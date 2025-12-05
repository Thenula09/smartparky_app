// District-based pricing model for Sri Lanka
class DistrictPricing {
  static const Map<String, Map<String, int>> pricing = {
    // Tier I: Highest Tier (Major Cities)
    'Colombo': {
      'car': 200,
      'bike': 50,
      'threeWheel': 100,
      'bus': 500,
      'lorry': 400,
    },
    'Gampaha': {
      'car': 190,
      'bike': 40,
      'threeWheel': 90,
      'bus': 480,
      'lorry': 380,
    },
    'Kalutara': {
      'car': 180,
      'bike': 40,
      'threeWheel': 80,
      'bus': 460,
      'lorry': 360,
    },
    'Kandy': {
      'car': 180,
      'bike': 40,
      'threeWheel': 80,
      'bus': 460,
      'lorry': 360,
    },

    // Tier II: Medium-High Tier (Regional Hubs)
    'Galle': {
      'car': 170,
      'bike': 40,
      'threeWheel': 70,
      'bus': 440,
      'lorry': 340,
    },
    'Kurunegala': {
      'car': 170,
      'bike': 40,
      'threeWheel': 70,
      'bus': 440,
      'lorry': 340,
    },
    'Matara': {
      'car': 160,
      'bike': 30,
      'threeWheel': 70,
      'bus': 420,
      'lorry': 320,
    },
    'Jaffna': {
      'car': 160,
      'bike': 30,
      'threeWheel': 70,
      'bus': 420,
      'lorry': 320,
    },
    'Anuradhapura': {
      'car': 160,
      'bike': 30,
      'threeWheel': 70,
      'bus': 420,
      'lorry': 320,
    },
    'Puttalam': {
      'car': 150,
      'bike': 30,
      'threeWheel': 60,
      'bus': 400,
      'lorry': 300,
    },

    // Tier III: Medium Tier (Developing Areas)
    'Batticaloa': {
      'car': 150,
      'bike': 30,
      'threeWheel': 60,
      'bus': 400,
      'lorry': 300,
    },
    'Ratnapura': {
      'car': 150,
      'bike': 30,
      'threeWheel': 60,
      'bus': 400,
      'lorry': 300,
    },
    'Badulla': {
      'car': 150,
      'bike': 30,
      'threeWheel': 60,
      'bus': 380,
      'lorry': 280,
    },
    'Kegalle': {
      'car': 140,
      'bike': 30,
      'threeWheel': 50,
      'bus': 380,
      'lorry': 280,
    },
    'Hambantota': {
      'car': 140,
      'bike': 30,
      'threeWheel': 50,
      'bus': 380,
      'lorry': 280,
    },
    'Nuwara Eliya': {
      'car': 140,
      'bike': 30,
      'threeWheel': 50,
      'bus': 360,
      'lorry': 260,
    },
    'Matale': {
      'car': 130,
      'bike': 20,
      'threeWheel': 50,
      'bus': 360,
      'lorry': 260,
    },
    'Polonnaruwa': {
      'car': 130,
      'bike': 20,
      'threeWheel': 50,
      'bus': 360,
      'lorry': 260,
    },

    // Tier IV: Medium-Low Tier (Rural/Northern)
    'Ampara': {
      'car': 120,
      'bike': 20,
      'threeWheel': 40,
      'bus': 340,
      'lorry': 240,
    },
    'Trincomalee': {
      'car': 120,
      'bike': 20,
      'threeWheel': 40,
      'bus': 340,
      'lorry': 240,
    },
    'Vavuniya': {
      'car': 110,
      'bike': 20,
      'threeWheel': 40,
      'bus': 320,
      'lorry': 220,
    },
    'Mannar': {
      'car': 110,
      'bike': 20,
      'threeWheel': 30,
      'bus': 320,
      'lorry': 220,
    },

    // Tier V: Lowest Tier (Least Urbanized)
    'Moneragala': {
      'car': 100,
      'bike': 20,
      'threeWheel': 30,
      'bus': 300,
      'lorry': 200,
    },
    'Kilinochchi': {
      'car': 100,
      'bike': 20,
      'threeWheel': 30,
      'bus': 300,
      'lorry': 200,
    },
    'Mullaitivu': {
      'car': 100,
      'bike': 20,
      'threeWheel': 30,
      'bus': 300,
      'lorry': 200,
    },
  };

  static List<String> get allDistricts => pricing.keys.toList()..sort();

  static Map<String, int>? getPricing(String district) {
    return pricing[district];
  }

  static String getVehicleIcon(String vehicleType) {
    switch (vehicleType) {
      case 'car':
        return '🚗';
      case 'bike':
        return '🏍️';
      case 'threeWheel':
        return '🛺';
      case 'bus':
        return '🚌';
      case 'lorry':
        return '🚛';
      default:
        return '🚗';
    }
  }

  static String getVehicleName(String vehicleType) {
    switch (vehicleType) {
      case 'car':
        return 'Car';
      case 'bike':
        return 'Bike';
      case 'threeWheel':
        return 'Three-Wheeler';
      case 'bus':
        return 'Bus';
      case 'lorry':
        return 'Lorry';
      default:
        return vehicleType;
    }
  }
}
