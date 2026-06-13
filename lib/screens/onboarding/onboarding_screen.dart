import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../constants/app_constants.dart';
import '../../models/user_model.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  
  String _selectedCity = AppConstants.cities.first;
  UserRole _selectedRole = UserRole.student;
  String? _selectedGrade;
  List<String> _selectedSubjects = [];
  String? _selectedQualification;
  int _hourlyRate = 500;
  
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _completeProfile() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedRole == UserRole.tutor && _selectedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one subject')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      
      await authProvider.createUserProfile(
        name: _nameController.text.trim(),
        city: _selectedCity,
        role: _selectedRole,
        grade: _selectedRole == UserRole.student ? _selectedGrade : null,
        subjects: _selectedRole == UserRole.tutor ? _selectedSubjects : null,
        qualification: _selectedRole == UserRole.tutor ? _selectedQualification : null,
        hourlyRate: _selectedRole == UserRole.tutor ? _hourlyRate : null,
      );

      if (mounted) {
        // Navigate to appropriate dashboard
        if (_selectedRole == UserRole.tutor) {
          Navigator.pushReplacementNamed(context, '/tutor-dashboard');
        } else {
          Navigator.pushReplacementNamed(context, '/student-dashboard');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16),
                
                // Welcome Text
                Text(
                  'Welcome to TutorLink!',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(int.parse(AppConstants.primaryColorHex.replaceAll('#', '0x'))),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Complete your profile to get started',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                // Name Field
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // City Dropdown
                DropdownButtonFormField<String>(
                  value: _selectedCity,
                  decoration: InputDecoration(
                    labelText: 'City',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.location_city_outlined),
                  ),
                  items: AppConstants.cities.map((city) {
                    return DropdownMenuItem(value: city, child: Text(city));
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCity = value!;
                    });
                  },
                ),
                const SizedBox(height: 24),

                // Role Selection
                Text(
                  'I am a',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile<UserRole>(
                        title: const Text('Student'),
                        subtitle: const Text('I need tutoring help'),
                        value: UserRole.student,
                        groupValue: _selectedRole,
                        onChanged: (value) {
                          setState(() {
                            _selectedRole = value!;
                          });
                        },
                        activeColor: Color(int.parse(AppConstants.primaryColorHex.replaceAll('#', '0x'))),
                      ),
                    ),
                    Expanded(
                      child: RadioListTile<UserRole>(
                        title: const Text('Tutor'),
                        subtitle: const Text('I want to teach'),
                        value: UserRole.tutor,
                        groupValue: _selectedRole,
                        onChanged: (value) {
                          setState(() {
                            _selectedRole = value!;
                          });
                        },
                        activeColor: Color(int.parse(AppConstants.primaryColorHex.replaceAll('#', '0x'))),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Student-specific fields
                if (_selectedRole == UserRole.student) ...[
                  DropdownButtonFormField<String?>(
                    value: _selectedGrade,
                    decoration: InputDecoration(
                      labelText: 'Grade/Class',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.school_outlined),
                    ),
                    hint: const Text('Select your grade'),
                    items: AppConstants.grades.map((grade) {
                      return DropdownMenuItem(value: grade, child: Text(grade));
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedGrade = value;
                      });
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Please select your grade';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                ],

                // Tutor-specific fields
                if (_selectedRole == UserRole.tutor) ...[
                  // Subjects Selection
                  Text(
                    'Subjects you can teach',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppConstants.subjects.map((subject) {
                      bool isSelected = _selectedSubjects.contains(subject);
                      return ChoiceChip(
                        label: Text(subject),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedSubjects.add(subject);
                            } else {
                              _selectedSubjects.remove(subject);
                            }
                          });
                        },
                        selectedColor: Color(int.parse(AppConstants.primaryColorHex.replaceAll('#', '0x'))).withOpacity(0.2),
                        checkmarkColor: Color(int.parse(AppConstants.primaryColorHex.replaceAll('#', '0x'))),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Qualification
                  DropdownButtonFormField<String?>(
                    value: _selectedQualification,
                    decoration: InputDecoration(
                      labelText: 'Qualification',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.menu_book_outlined),
                    ),
                    hint: const Text('Select your qualification'),
                    items: AppConstants.qualifications.map((qual) {
                      return DropdownMenuItem(value: qual, child: Text(qual));
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedQualification = value;
                      });
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Please select your qualification';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Hourly Rate Slider
                  Text(
                    'Expected Hourly Rate: Rs. $_hourlyRate',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Slider(
                    value: _hourlyRate.toDouble(),
                    min: 300,
                    max: 2000,
                    divisions: 34,
                    label: 'Rs. $_hourlyRate',
                    activeColor: Color(int.parse(AppConstants.primaryColorHex.replaceAll('#', '0x'))),
                    onChanged: (value) {
                      setState(() {
                        _hourlyRate = value.toInt();
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                ],

                // Submit Button
                ElevatedButton(
                  onPressed: _isLoading ? null : _completeProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(int.parse(AppConstants.primaryColorHex.replaceAll('#', '0x'))),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    minimumSize: const Size(double.infinity, 56),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Get Started',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
