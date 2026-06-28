class User {
  final int? id;
  final String username;
  final String passwordHash;
  final String role; // Admin, Doctor, Receptionist
  final String? pin; // Hashed pin for doctor
  final DateTime createdAt;

  User({
    this.id,
    required this.username,
    required this.passwordHash,
    required this.role,
    this.pin,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'password_hash': passwordHash,
      'role': role,
      'pin': pin,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as int?,
      username: map['username'] as String,
      passwordHash: map['password_hash'] as String,
      role: map['role'] as String,
      pin: map['pin'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

class Patient {
  final int? id;
  final String fullName;
  final int age;
  final String gender; // Male, Female
  final String phone;
  final String? address;
  final DateTime createdAt;

  Patient({
    this.id,
    required this.fullName,
    required this.age,
    required this.gender,
    required this.phone,
    this.address,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'full_name': fullName,
      'age': age,
      'gender': gender,
      'phone': phone,
      'address': address,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Patient.fromMap(Map<String, dynamic> map) {
    return Patient(
      id: map['id'] as int?,
      fullName: map['full_name'] as String,
      age: map['age'] as int,
      gender: map['gender'] as String,
      phone: map['phone'] as String,
      address: map['address'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

class Visit {
  final int? id;
  final int patientId;
  final String tokenNumber;
  final DateTime visitDate;
  final String visitType; // New Patient, Follow-up, Delivery Pickup
  final String status; // Waiting, With Doctor, With Admin, Done
  final String? notes;
  final DateTime createdAt;

  Visit({
    this.id,
    required this.patientId,
    required this.tokenNumber,
    required this.visitDate,
    required this.visitType,
    required this.status,
    this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patient_id': patientId,
      'token_number': tokenNumber,
      'visit_date': visitDate.toIso8601String(),
      'visit_type': visitType,
      'status': status,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Visit.fromMap(Map<String, dynamic> map) {
    return Visit(
      id: map['id'] as int?,
      patientId: map['patient_id'] as int,
      tokenNumber: map['token_number'] as String,
      visitDate: DateTime.parse(map['visit_date'] as String),
      visitType: map['visit_type'] as String,
      status: map['status'] as String,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

class Prescription {
  final int? id;
  final int visitId;
  final double? rightSph;
  final double? rightCyl;
  final int? rightAxis;
  final double? rightAdd;
  final double? rightPd;
  final double? leftSph;
  final double? leftCyl;
  final int? leftAxis;
  final double? leftAdd;
  final double? leftPd;
  final String diagnosis; // Comma separated: Myopia, Hyperopia, Astigmatism, Presbyopia, Normal
  final String? doctorNotes;
  final DateTime createdAt;

  Prescription({
    this.id,
    required this.visitId,
    this.rightSph,
    this.rightCyl,
    this.rightAxis,
    this.rightAdd,
    this.rightPd,
    this.leftSph,
    this.leftCyl,
    this.leftAxis,
    this.leftAdd,
    this.leftPd,
    required this.diagnosis,
    this.doctorNotes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'visit_id': visitId,
      'right_sph': rightSph,
      'right_cyl': rightCyl,
      'right_axis': rightAxis,
      'right_add': rightAdd,
      'right_pd': rightPd,
      'left_sph': leftSph,
      'left_cyl': leftCyl,
      'left_axis': leftAxis,
      'left_add': leftAdd,
      'left_pd': leftPd,
      'diagnosis': diagnosis,
      'doctor_notes': doctorNotes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Prescription.fromMap(Map<String, dynamic> map) {
    return Prescription(
      id: map['id'] as int?,
      visitId: map['visit_id'] as int,
      rightSph: map['right_sph'] != null ? (map['right_sph'] as num).toDouble() : null,
      rightCyl: map['right_cyl'] != null ? (map['right_cyl'] as num).toDouble() : null,
      rightAxis: map['right_axis'] as int?,
      rightAdd: map['right_add'] != null ? (map['right_add'] as num).toDouble() : null,
      rightPd: map['right_pd'] != null ? (map['right_pd'] as num).toDouble() : null,
      leftSph: map['left_sph'] != null ? (map['left_sph'] as num).toDouble() : null,
      leftCyl: map['left_cyl'] != null ? (map['left_cyl'] as num).toDouble() : null,
      leftAxis: map['left_axis'] as int?,
      leftAdd: map['left_add'] != null ? (map['left_add'] as num).toDouble() : null,
      leftPd: map['left_pd'] != null ? (map['left_pd'] as num).toDouble() : null,
      diagnosis: map['diagnosis'] as String,
      doctorNotes: map['doctor_notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

class Frame {
  final int? id;
  final String name;
  final String brand;
  final String? model;
  final String shape; // Rimless, Half-rim, Full-rim, Kids, Sports
  final String? color;
  final String? material; // Metal, Acetate, TR90, Titanium, Wood
  final String genderTarget; // Men, Women, Unisex, Kids
  final double price;
  final int stockQty;
  final String? notes;
  final DateTime createdAt;

  Frame({
    this.id,
    required this.name,
    required this.brand,
    this.model,
    required this.shape,
    this.color,
    this.material,
    required this.genderTarget,
    required this.price,
    required this.stockQty,
    this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'brand': brand,
      'model': model,
      'shape': shape,
      'color': color,
      'material': material,
      'gender_target': genderTarget,
      'price': price,
      'stock_qty': stockQty,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Frame.fromMap(Map<String, dynamic> map) {
    return Frame(
      id: map['id'] as int?,
      name: map['name'] as String,
      brand: map['brand'] as String,
      model: map['model'] as String?,
      shape: map['shape'] as String,
      color: map['color'] as String?,
      material: map['material'] as String?,
      genderTarget: map['gender_target'] as String,
      price: (map['price'] as num).toDouble(),
      stockQty: map['stock_qty'] as int,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

class Lens {
  final int? id;
  final String type; // Single Vision, Bifocal, Progressive, Photochromic, Blue Cut, Anti-Glare, Reading Lens
  final String material; // CR-39, Polycarbonate, Hi-Index 1.67, Hi-Index 1.74, Trivex
  final String? brand;
  final String coating; // Comma separated: AR, UV400, Scratch Resistant, Hydrophobic, Blue Light Filter
  final String? powerRange;
  final double price;
  final int stockQty;
  final String? notes;
  final DateTime createdAt;

  Lens({
    this.id,
    required this.type,
    required this.material,
    this.brand,
    required this.coating,
    this.powerRange,
    required this.price,
    required this.stockQty,
    this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'material': material,
      'brand': brand,
      'coating': coating,
      'power_range': powerRange,
      'price': price,
      'stock_qty': stockQty,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Lens.fromMap(Map<String, dynamic> map) {
    return Lens(
      id: map['id'] as int?,
      type: map['type'] as String,
      material: map['material'] as String,
      brand: map['brand'] as String?,
      coating: map['coating'] as String,
      powerRange: map['power_range'] as String?,
      price: (map['price'] as num).toDouble(),
      stockQty: map['stock_qty'] as int,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

class Order {
  final int? id;
  final int visitId;
  final int? frameId;
  final int? lensId;
  final double? framePrice;
  final double? lensPrice;
  final double? extraCharges;
  final double totalAmount;
  final double advancePaid;
  final double balanceDue;
  final String status; // PENDING, READY, DELIVERED, CANCELLED
  final DateTime? deliveryDate;
  final String? notes;
  final DateTime createdAt;

  Order({
    this.id,
    required this.visitId,
    this.frameId,
    this.lensId,
    this.framePrice,
    this.lensPrice,
    this.extraCharges,
    required this.totalAmount,
    required this.advancePaid,
    required this.balanceDue,
    required this.status,
    this.deliveryDate,
    this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'visit_id': visitId,
      'frame_id': frameId,
      'lens_id': lensId,
      'frame_price': framePrice,
      'lens_price': lensPrice,
      'extra_charges': extraCharges,
      'total_amount': totalAmount,
      'advance_paid': advancePaid,
      'balance_due': balanceDue,
      'status': status,
      'delivery_date': deliveryDate?.toIso8601String(),
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Order.fromMap(Map<String, dynamic> map) {
    return Order(
      id: map['id'] as int?,
      visitId: map['visit_id'] as int,
      frameId: map['frame_id'] as int?,
      lensId: map['lens_id'] as int?,
      framePrice: map['frame_price'] != null ? (map['frame_price'] as num).toDouble() : null,
      lensPrice: map['lens_price'] != null ? (map['lens_price'] as num).toDouble() : null,
      extraCharges: map['extra_charges'] != null ? (map['extra_charges'] as num).toDouble() : null,
      totalAmount: (map['total_amount'] as num).toDouble(),
      advancePaid: (map['advance_paid'] as num).toDouble(),
      balanceDue: (map['balance_due'] as num).toDouble(),
      status: map['status'] as String,
      deliveryDate: map['delivery_date'] != null ? DateTime.parse(map['delivery_date'] as String) : null,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
