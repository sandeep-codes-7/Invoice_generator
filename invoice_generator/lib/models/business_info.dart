class BusinessInfo {
  final String name;
  final String address;
  final String phone;
  final String email;
  // final String gstNumber;

  const BusinessInfo({
    required this.name,
    required this.address,
    required this.phone,
    required this.email,
    // required this.gstNumber,
  });
}

// ── Default hardcoded business ──────────────────────────────────────────────
const kBusinessInfo = BusinessInfo(
  name: 'Sanjay Solutions',
  address: 'Achanta, WestGodavari, Andhra Pradesh 534123',
  phone: '9550452942',
  email: 'karemsanjay6@gmail.com',
  // gstNumber: '',
);