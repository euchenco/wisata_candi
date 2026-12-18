
import 'dart:convert';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wisata_candi/widgets/edit_fullname_dialog.dart';

import '../widgets/profile_info_item.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool isSignedIn = false;
  String fullName = '';
  String userName = '';
  int favoriteCandiCount = 0;

  Uint8List? profileImageBytes;

  final ImagePicker picker = ImagePicker();

  // Mengambil data pengguna
  Future<void> loadUserData() async {
    final prefs = await SharedPreferences.getInstance();

    final signedIn = prefs.getBool('isSignedIn') ?? false;
    final savedImage = prefs.getString('profile_image_base64');

    String decryptedName = '';
    String decryptedUsername = '';

    if (signedIn) {
      try {
        final keyString = prefs.getString('key') ?? '';
        final ivString = prefs.getString('iv') ?? '';

        final encryptedName = prefs.getString('fullname') ?? '';
        final encryptedUsername = prefs.getString('username') ?? '';

        if (keyString.isNotEmpty &&
            ivString.isNotEmpty &&
            encryptedName.isNotEmpty &&
            encryptedUsername.isNotEmpty) {
          final key = encrypt.Key.fromBase64(keyString);
          final iv = encrypt.IV.fromBase64(ivString);

          final encrypter = encrypt.Encrypter(
            encrypt.AES(key),
          );

          decryptedName = encrypter.decrypt64(
            encryptedName,
            iv: iv,
          );

          decryptedUsername = encrypter.decrypt64(
            encryptedUsername,
            iv: iv,
          );
        }
      } catch (e) {
        debugPrint('Gagal mengambil data pengguna: $e');
      }
    }

    Uint8List? imageBytes;

    if (signedIn && savedImage != null && savedImage.isNotEmpty) {
      try {
        imageBytes = base64Decode(savedImage);
      } catch (e) {
        debugPrint('Gagal membaca foto profil: $e');
      }
    }

    if (!mounted) return;

    setState(() {
      isSignedIn = signedIn;
      fullName = decryptedName;
      userName = decryptedUsername;
      profileImageBytes = imageBytes;
    });
  }

  // Menghitung jumlah candi favorit
  Future<void> loadFavoriteCount() async {
    final prefs = await SharedPreferences.getInstance();

    final keys = prefs.getKeys();

    int count = 0;

    for (final key in keys) {
      if (key.startsWith('favorite_') &&
          prefs.getBool(key) == true) {
        count++;
      }
    }

    if (!mounted) return;

    setState(() {
      favoriteCandiCount = count;
    });
  }

  @override
  void initState() {
    super.initState();

    loadUserData();
    loadFavoriteCount();
  }

  // Menuju halaman Sign In
  Future<void> signIn() async {
    await Navigator.pushNamed(context, '/signin');

    if (!mounted) return;

    await loadUserData();
  }

  // Keluar dari akun
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool('isSignedIn', false);
    await prefs.setString('fullname', '');
    await prefs.setString('username', '');
    await prefs.setString('password', '');

    await prefs.remove('profile_image_base64');

    if (!mounted) return;

    setState(() {
      isSignedIn = false;
      fullName = '';
      userName = '';
      profileImageBytes = null;
    });
  }

  // Mengambil gambar dari galeri atau kamera
  Future<void> getImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 800,
      );

      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(
        'profile_image_base64',
        base64Encode(bytes),
      );

      if (!mounted) return;

      setState(() {
        profileImageBytes = bytes;
      });
    } catch (e) {
      debugPrint('Gagal mengambil gambar: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil gambar: $e'),
        ),
      );
    }
  }

  // Menampilkan pilihan galeri dan kamera
  void showPicker() {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  getImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Ambil Foto'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  getImage(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // Menampilkan foto profil
  ImageProvider get profileImageProvider {
    if (profileImageBytes != null) {
      return MemoryImage(profileImageBytes!);
    }

    return const AssetImage(
      'images/placeholder_image.png',
    );
  }

  // Mengubah nama lengkap
  Future<void> editFullName() async {
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return EditFullNameDialog(
          initialName: fullName,
        );
      },
    );

    if (!mounted ||
        newName == null ||
        newName.trim().isEmpty) {
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();

      final keyString = prefs.getString('key') ?? '';
      final ivString = prefs.getString('iv') ?? '';

      if (keyString.isEmpty || ivString.isEmpty) {
        throw Exception(
          'Encryption key atau IV tidak ditemukan',
        );
      }

      final key = encrypt.Key.fromBase64(keyString);
      final iv = encrypt.IV.fromBase64(ivString);

      final encrypter = encrypt.Encrypter(
        encrypt.AES(key),
      );

      final encryptedName = encrypter.encrypt(
        newName.trim(),
        iv: iv,
      );

      await prefs.setString(
        'fullname',
        encryptedName.base64,
      );

      if (!mounted) return;

      setState(() {
        fullName = newName.trim();
      });

      debugPrint('Nama berhasil diperbarui');
    } catch (e) {
      debugPrint('Gagal mengubah nama: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            height: 200,
            width: double.infinity,
            color: Colors.deepPurple,
          ),

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
            ),
            child: Column(
              children: [
                // Foto profil
                Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: 150,
                    ),
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.deepPurple,
                              width: 2,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: CircleAvatar(
                            radius: 50,
                            backgroundImage: profileImageProvider,
                          ),
                        ),

                        if (isSignedIn)
                          IconButton(
                            onPressed: showPicker,
                            icon: Icon(
                              Icons.camera_alt,
                              color: Colors.deepPurple[50],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                Divider(
                  color: Colors.deepPurple[100],
                ),

                const SizedBox(height: 4),

                // Username
                ProfileInfoItem(
                  icon: Icons.lock,
                  label: 'Pengguna',
                  value: userName,
                  iconColor: Colors.amber,
                ),

                const SizedBox(height: 4),

                Divider(
                  color: Colors.deepPurple[100],
                ),

                const SizedBox(height: 4),

                // Nama lengkap
                ProfileInfoItem(
                  icon: Icons.person,
                  label: 'Nama',
                  value: fullName,
                  showEditIcon: isSignedIn,
                  onEditPressed: editFullName,
                  iconColor: Colors.blue,
                ),

                const SizedBox(height: 4),

                Divider(
                  color: Colors.deepPurple[100],
                ),

                const SizedBox(height: 4),

                // Jumlah favorit
                ProfileInfoItem(
                  icon: Icons.favorite,
                  label: 'Favorit',
                  value: favoriteCandiCount.toString(),
                  iconColor: Colors.red,
                ),

                const SizedBox(height: 4),

                Divider(
                  color: Colors.deepPurple[100],
                ),

                const SizedBox(height: 20),

                // Tombol Sign In / Sign Out
                isSignedIn
                    ? TextButton(
                        onPressed: signOut,
                        child: const Text('Sign Out'),
                      )
                    : TextButton(
                        onPressed: signIn,
                        child: const Text('Sign In'),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
