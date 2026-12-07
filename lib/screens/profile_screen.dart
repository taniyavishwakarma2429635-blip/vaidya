import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../services/user_session.dart';

/// Detailed profile screen — shows the logged-in user's name/email (from
/// [UserSession]) plus editable health-relevant fields (age, blood group,
/// emergency contact) persisted locally via [SharedPreferences]. Reached
/// from the Home screen's bottom nav "Profile" icon and the `/profile`
/// route.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _keyAge = 'profile_age';
  static const _keyBloodGroup = 'profile_blood_group';
  static const _keyEmergencyName = 'profile_emergency_name';
  static const _keyEmergencyPhone = 'profile_emergency_phone';

  bool _isEditing = false;
  bool _isLoading = true;

  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _emergencyNameController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();

  final List<String> _bloodGroups = const [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-',
  ];

  /// null = not set. It must always be null OR one of [_bloodGroups],
  /// otherwise the DropdownButton crashes.
  String? _selectedBloodGroup;

  @override
  void initState() {
    super.initState();
    _nameController.text = UserSession.userName;
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final saved = prefs.getString(_keyBloodGroup);
    setState(() {
      _ageController.text = prefs.getString(_keyAge) ?? '';
      // Old saved values like "Unknown" are ignored (not in the list).
      _selectedBloodGroup = _bloodGroups.contains(saved) ? saved : null;
      _emergencyNameController.text = prefs.getString(_keyEmergencyName) ?? '';
      _emergencyPhoneController.text = prefs.getString(_keyEmergencyPhone) ?? '';
      _isLoading = false;
    });
  }

  Future<void> _saveProfile() async {
    final prefs = await SharedPreferences.getInstance();
    UserSession.userName = _nameController.text.trim().isEmpty
        ? UserSession.userName
        : _nameController.text.trim();
    UserSession.save(); // remember the (possibly changed) name
    await prefs.setString(_keyAge, _ageController.text.trim());
    if (_selectedBloodGroup == null) {
      await prefs.remove(_keyBloodGroup);
    } else {
      await prefs.setString(_keyBloodGroup, _selectedBloodGroup!);
    }
    await prefs.setString(_keyEmergencyName, _emergencyNameController.text.trim());
    await prefs.setString(_keyEmergencyPhone, _emergencyPhoneController.text.trim());

    if (!mounted) return;
    setState(() => _isEditing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated')),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to use the app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // close dialog
              UserSession.logout(); // clears the saved login too
              Navigator.of(context).pushNamedAndRemoveUntil(
                '/login',
                (route) => false,
              );
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.indigoDark,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(gradient: AppColors.indigoGradient),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF6F8FC),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSectionCard(
                                  title: 'Personal Info',
                                  children: [
                                    _buildField(
                                      label: 'Name',
                                      controller: _nameController,
                                      icon: Icons.person_outline_rounded,
                                    ),
                                    _buildField(
                                      label: 'Age',
                                      controller: _ageController,
                                      icon: Icons.cake_outlined,
                                      keyboardType: TextInputType.number,
                                    ),
                                    _buildBloodGroupField(),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                _buildSectionCard(
                                  title: 'Emergency Contact',
                                  children: [
                                    _buildField(
                                      label: 'Contact Name',
                                      controller: _emergencyNameController,
                                      icon: Icons.contact_emergency_outlined,
                                    ),
                                    _buildField(
                                      label: 'Contact Phone',
                                      controller: _emergencyPhoneController,
                                      icon: Icons.phone_outlined,
                                      keyboardType: TextInputType.phone,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 28),
                                _buildActionButtons(),
                              ],
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- Header with avatar ----------------
  Widget _buildHeader(BuildContext context) {
    final initial = UserSession.userName.isNotEmpty
        ? UserSession.userName[0].toUpperCase()
        : '?';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).maybePop(),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_back, color: Colors.white, size: 16),
                ),
              ),
              const SizedBox(width: 14),
              const Text(
                'Profile',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _isLoading
                    ? null
                    : () {
                        if (_isEditing) {
                          _saveProfile();
                        } else {
                          setState(() => _isEditing = true);
                        }
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isEditing ? Icons.check_rounded : Icons.edit_outlined,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _isEditing ? 'Save' : 'Edit',
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              gradient: AppColors.indigoGradient,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
            ),
            child: Center(
              child: Text(
                initial,
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            UserSession.userName,
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          if (UserSession.email.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              UserSession.email,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 12,
                color: Colors.white.withOpacity(0.75),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------- Section card ----------------
  Widget _buildSectionCard({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.darkText,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  // ---------------- Editable field ----------------
  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: _isEditing
          ? TextField(
              controller: controller,
              keyboardType: keyboardType,
              style: AppTextStyles.body,
              decoration: InputDecoration(
                labelText: label,
                prefixIcon: Icon(icon, size: 18, color: AppColors.mutedText),
                filled: true,
                fillColor: const Color(0xFFF6F8FC),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.indigoDark, width: 1.5),
                ),
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: AppColors.mutedText),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: AppTextStyles.muted),
                      const SizedBox(height: 2),
                      Text(
                        controller.text.isEmpty ? 'Not set' : controller.text,
                        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  // ---------------- Blood group dropdown/display ----------------
  Widget _buildBloodGroupField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: _isEditing
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F8FC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  // null is safe: shows the hint instead of crashing.
                  value: _bloodGroups.contains(_selectedBloodGroup)
                      ? _selectedBloodGroup
                      : null,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  hint: const Text('Select your blood group'),
                  items: _bloodGroups
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedBloodGroup = val);
                  },
                ),
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Icon(Icons.bloodtype_outlined, size: 18, color: AppColors.mutedText),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Blood Group', style: AppTextStyles.muted),
                      const SizedBox(height: 2),
                      Text(
                        _selectedBloodGroup ?? 'Not set',
                        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  // ---------------- Logout button ----------------
  Widget _buildActionButtons() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _confirmLogout,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: const BorderSide(color: AppColors.danger),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: const Icon(Icons.logout_rounded, size: 18),
        label: const Text(
          'Log Out',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}