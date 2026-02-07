import 'package:chat_ui_v2/providers/theme_provider.dart';
import 'package:chat_ui_v2/screens/edit_profile_screen.dart';
import 'package:chat_ui_v2/screens/login_screen.dart';
import 'package:chat_ui_v2/services/auth_service.dart';
import 'package:chat_ui_v2/services/chat_service.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'chat_screen.dart';

class PersonaSelectionScreen extends StatefulWidget {
  const PersonaSelectionScreen({super.key});

  @override
  State<PersonaSelectionScreen> createState() => _PersonaSelectionScreenState();
}

class _PersonaSelectionScreenState extends State<PersonaSelectionScreen> {
  final AuthService _auth = AuthService();
  final ChatService _chatService = ChatService();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _drawerSearchController = TextEditingController();

  List<Map<String, dynamic>> _allPersonas = [];
  List<Map<String, dynamic>> _filteredPersonas = [];
  List<Map<String, dynamic>> _filteredPersonasInDrawer = [];

  final List<Map<String, dynamic>> _defaultPersonas = [
    {'name': 'Math Teacher', 'icon': Icons.calculate, 'color': Colors.orange[200]},
    {'name': 'English Teacher', 'icon': Icons.spellcheck, 'color': Colors.lightBlue[200]},
    {'name': 'Lawyer', 'icon': Icons.gavel, 'color': Colors.brown[200]},
    {'name': 'Doctor Consultant', 'icon': Icons.medical_services, 'color': Colors.red[200]},
    {'name': 'Web Developer Expert', 'icon': Icons.code, 'color': Colors.purple[200]},
  ];

  @override
  void initState() {
    super.initState();
    _allPersonas = _defaultPersonas.map((p) => Map<String, dynamic>.from(p)).toList();
    _filteredPersonas = _allPersonas;
    _filteredPersonasInDrawer = _allPersonas;
    _searchController.addListener(_filterPersonas);
    _drawerSearchController.addListener(_filterPersonasForDrawer);
  }

  void _filterPersonas() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredPersonas = _allPersonas.where((p) => p['name'].toLowerCase().contains(query)).toList();
    });
  }

  void _filterPersonasForDrawer() {
    final query = _drawerSearchController.text.toLowerCase();
    setState(() {
      _filteredPersonasInDrawer = _allPersonas.where((p) => p['name'].toLowerCase().contains(query)).toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _drawerSearchController.dispose();
    super.dispose();
  }

  void _navigateToEditProfile() {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const EditProfileScreen()),
    ).then((_) => setState(() {}));
  }

  Future<void> _logout() async {
    await _auth.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (Route<dynamic> route) => false,
      );
    }
  }

  void _startChat(Map<String, dynamic> persona) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          persona: persona['name'] as String,
          bubbleColor: persona['color'] as Color?,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose Your Persona'),
        backgroundColor: Colors.teal[600],
      ),
      drawer: _buildDrawer(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search Personas...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
              ),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 16.0),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
                childAspectRatio: 1.0,
              ),
              itemCount: _filteredPersonas.length,
              itemBuilder: (context, index) {
                final persona = _filteredPersonas[index];
                return InkWell(
                  onTap: () => _startChat(persona),
                  child: Card(
                    elevation: 4.0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(persona['icon'] as IconData, size: 50.0, color: Colors.teal[600]),
                        const SizedBox(height: 12.0),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: Text(
                            persona['name'] as String,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    final User? currentUser = FirebaseAuth.instance.currentUser;

    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return Drawer(
          child: Column(
            children: [
              UserAccountsDrawerHeader(
                accountName: Text(currentUser?.displayName ?? 'No Name'),
                accountEmail: Row(
                  children: [
                    Text(currentUser?.email ?? 'No Email'),
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.white, size: 18),
                      onPressed: _navigateToEditProfile,
                      tooltip: 'Edit Profile',
                    ),
                  ],
                ),
                currentAccountPicture: CircleAvatar(
                  backgroundImage: currentUser?.photoURL != null ? NetworkImage(currentUser!.photoURL!) : null,
                  backgroundColor: Colors.white,
                  child: (currentUser?.photoURL == null)
                      ? Text(
                          currentUser?.email?.substring(0, 1).toUpperCase() ?? 'U',
                          style: TextStyle(fontSize: 40.0, color: Colors.teal[600]),
                        )
                      : null,
                ),
                decoration: BoxDecoration(color: Colors.teal[600]),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: _drawerSearchController,
                  decoration: InputDecoration(
                    hintText: 'Search in Drawer...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: _filteredPersonasInDrawer.length,
                  itemBuilder: (context, index) {
                    final persona = _filteredPersonasInDrawer[index];
                    return ListTile(
                      leading: Icon(persona['icon'] as IconData, color: Colors.teal[600]),
                      title: Text(persona['name'] as String),
                      onTap: () {
                        Navigator.pop(context);
                        _startChat(persona);
                      },
                    );
                  },
                ),
              ),
              const Divider(),
              SwitchListTile(
                title: const Text('Dark Mode'),
                value: themeProvider.themeMode == ThemeMode.dark,
                onChanged: (value) {
                  Provider.of<ThemeProvider>(context, listen: false).toggleTheme();
                },
                secondary: Icon(
                  themeProvider.themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode,
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: _logout,
              ),
            ],
          ),
        );
      },
    );
  }
}
