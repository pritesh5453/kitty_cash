import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class EditProfileScreen extends StatefulWidget {
  final String? name;

  const EditProfileScreen({super.key, this.name});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final dobController = TextEditingController();
  final addressController = TextEditingController();
  final cityController = TextEditingController();
  final pincodeController = TextEditingController();
  final stateController = TextEditingController();

  String? gender;
  DateTime? selectedDob;

  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    nameController.text = widget.name ?? "";
    fetchKycDetails();
  }

  // ================= GET KYC DETAILS =================
  Future<void> fetchKycDetails() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("auth_token");
      if (token == null) return;

      final response = await http.get(
        Uri.parse("https://kittycash.co.in/api/kyc/details"),
        headers: {
          "Authorization": "Bearer $token",
          "Accept": "application/json",
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        final kyc = data["data"];

        nameController.text =
            kyc["name"] != null && kyc["name"].toString().isNotEmpty
            ? kyc["name"]
            : (widget.name ?? "");
        phoneController.text = kyc["phone"] ?? "";
        addressController.text = kyc["address"] ?? "";
        cityController.text = kyc["city"] ?? "";
        stateController.text = kyc["state"] ?? "";
        pincodeController.text = kyc["postal_code"] ?? "";
        gender = kyc["gender"];

        // Date formatting
        if (kyc["date_of_birth"] != null &&
            kyc["date_of_birth"].toString().isNotEmpty) {
          final date = DateTime.parse(kyc["date_of_birth"]);
          selectedDob = date;
          dobController.text =
              "${date.day.toString().padLeft(2, '0')}/"
              "${date.month.toString().padLeft(2, '0')}/"
              "${date.year}";
        }
      }
    } catch (e) {
      debugPrint("KYC Fetch Error: $e");
    }

    setState(() => isLoading = false);
  }

  // ================= UPDATE PROFILE =================
  Future<void> updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isSaving = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("auth_token");
      if (token == null) {
        print("❌ No auth token found");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Authentication error. Please log in again."),
          ),
        );
        setState(() => isSaving = false);
        return;
      }

      // Prepare request body with UTC date
      // Prepare request body
      final body = {
        "name": nameController.text.trim(),
        "phone": phoneController.text.trim(),
        "date_of_birth": selectedDob != null
            ? "${selectedDob!.year.toString().padLeft(4, '0')}-${selectedDob!.month.toString().padLeft(2, '0')}-${selectedDob!.day.toString().padLeft(2, '0')}"
            : "",
        "gender": gender ?? "",
        "address": addressController.text.trim(),
        "city": cityController.text.trim(),
        "state": stateController.text.trim(),
        "postal_code": pincodeController.text.trim(),
      };

      print(
        "📤 Sending request to: https://kittycash.co.in/api/kyc/update-profile",
      );
      print("🔑 Token present: ${token.substring(0, 10)}...");
      print("📦 Request body: $body");

      final response = await http.post(
        Uri.parse("https://kittycash.co.in/api/kyc/update-profile"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode(body),
      );

      print("📥 Response status: ${response.statusCode}");
      print("📥 Response body: ${response.body}");

      final data = jsonDecode(response.body);
      String message = data["message"] ?? "Unknown error";

      if (response.statusCode == 200 && data["success"] == true) {
        print("✅ Update successful: $message");
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
        Navigator.pop(context, true);
      } else {
        print("❌ Update failed: $message");
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Update failed: $message")));
      }
    } catch (e) {
      print("🔥 Exception caught: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Something went wrong: $e")));
    } finally {
      setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: Column(
        children: [
          _header(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _formCard(),
                    const SizedBox(height: 20),
                    _saveButton(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Container(
      height: 120,
      width: double.infinity,
      padding: const EdgeInsets.only(top: 50, left: 16, right: 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0D6EFD), Color(0xFF4D8BFF)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 8),
          const Text(
            "Edit Profile",
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _formCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field("Full Name", nameController, Icons.person_outline),
          const SizedBox(height: 16),
          _field(
            "Phone Number",
            phoneController,
            Icons.phone_outlined,
            keyboard: TextInputType.phone,
            maxLength: 10,
          ),
          const SizedBox(height: 16),
          _dateField(),
          const SizedBox(height: 16),
          _genderField(),
          const SizedBox(height: 16),
          _field("Address", addressController, Icons.location_on_outlined),
          const SizedBox(height: 16),
          _field("City", cityController, Icons.location_city),
          const SizedBox(height: 16),
          _field("State", stateController, Icons.map_outlined),
          const SizedBox(height: 16),
          _field(
            "Postal Code",
            pincodeController,
            Icons.pin_drop_outlined,
            keyboard: TextInputType.number,
            maxLength: 6,
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType keyboard = TextInputType.text,
    int? maxLength,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF666666),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboard,
          maxLength: maxLength,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return "$label is required";
            }
            if (label == "Phone Number" && value.length != 10) {
              return "Phone number must be 10 digits";
            }
            if (label == "Postal Code" && value.length != 6) {
              return "Postal code must be 6 digits";
            }
            return null;
          },
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color(0xFF0D6EFD), size: 20),
            hintText: "Enter $label",
            filled: true,
            fillColor: const Color(0xFFF8F9FA),
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF0D6EFD), width: 1),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1),
            ),
            counterText: maxLength != null ? null : '',
          ),
        ),
      ],
    );
  }

  Widget _dateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Date of Birth",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF666666),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: dobController,
          readOnly: true,
          validator: (v) =>
              v == null || v.isEmpty ? "Date of birth is required" : null,
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              firstDate: DateTime(1950),
              lastDate: DateTime.now(),
              initialDate: selectedDob ?? DateTime(2000),
            );

            if (date != null) {
              setState(() {
                selectedDob = date;
                dobController.text =
                    "${date.day.toString().padLeft(2, '0')}/"
                    "${date.month.toString().padLeft(2, '0')}/"
                    "${date.year}";
              });
            }
          },
          decoration: InputDecoration(
            prefixIcon: const Icon(
              Icons.calendar_today_outlined,
              color: Color(0xFF0D6EFD),
              size: 20,
            ),
            hintText: "DD/MM/YYYY",
            filled: true,
            fillColor: const Color(0xFFF8F9FA),
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF0D6EFD), width: 1),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1),
            ),
          ),
        ),
      ],
    );
  }

  Widget _genderField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Gender",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF666666),
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: gender,
          hint: const Text("Select Gender"),
          validator: (v) => v == null ? "Please select gender" : null,
          items: const [
            DropdownMenuItem(value: "male", child: Text("Male")),
            DropdownMenuItem(value: "female", child: Text("Female")),
            DropdownMenuItem(value: "other", child: Text("Other")),
          ],
          onChanged: (v) => setState(() => gender = v),
          decoration: InputDecoration(
            prefixIcon: const Icon(
              Icons.person_outline,
              color: Color(0xFF0D6EFD),
              size: 20,
            ),
            filled: true,
            fillColor: const Color(0xFFF8F9FA),
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF0D6EFD), width: 1),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1),
            ),
          ),
        ),
      ],
    );
  }

  Widget _saveButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: isSaving ? null : updateProfile,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0D6EFD),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: isSaving
            ? const CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              )
            : const Text(
                "Save Changes",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    dobController.dispose();
    addressController.dispose();
    cityController.dispose();
    pincodeController.dispose();
    stateController.dispose();
    super.dispose();
  }
}
