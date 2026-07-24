import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double _recognitionThreshold = AppConstants.recognitionThreshold;
  double _blinkThreshold = AppConstants.blinkEyeOpenThreshold;
  double _smileThreshold = AppConstants.smileProbabilityThreshold;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _recognitionThreshold = prefs.getDouble('recognition_threshold') ?? AppConstants.recognitionThreshold;
        _blinkThreshold = prefs.getDouble('blink_threshold') ?? AppConstants.blinkEyeOpenThreshold;
        _smileThreshold = prefs.getDouble('smile_threshold') ?? AppConstants.smileProbabilityThreshold;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('recognition_threshold', _recognitionThreshold);
    await prefs.setDouble('blink_threshold', _blinkThreshold);
    await prefs.setDouble('smile_threshold', _smileThreshold);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Settings saved successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _resetSettings() async {
    if (mounted) {
      setState(() {
        _recognitionThreshold = AppConstants.recognitionThreshold;
        _blinkThreshold = AppConstants.blinkEyeOpenThreshold;
        _smileThreshold = AppConstants.smileProbabilityThreshold;
      });
    }
    await _saveSettings();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recognition Sensitivity',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Euclidean Distance Threshold. A lower value means stricter face matching (less false matches but harder to login), while a higher value is more lenient.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Threshold:'),
                          Text(
                            _recognitionThreshold.toStringAsFixed(2),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Slider(
                        value: _recognitionThreshold,
                        min: 0.4,
                        max: 1.5,
                        divisions: 22,
                        label: _recognitionThreshold.toStringAsFixed(2),
                        onChanged: (value) {
                          setState(() {
                            _recognitionThreshold = value;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Liveness Detection Sensitivity',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Blink Threshold
                      Text(
                        'Blink Sensitivity (Eye Closed Probability)',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const Text(
                        'Detects eyes closed when open probability falls below this threshold.',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Threshold:'),
                          Text(
                            _blinkThreshold.toStringAsFixed(2),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Slider(
                        value: _blinkThreshold,
                        min: 0.05,
                        max: 0.4,
                        divisions: 7,
                        label: _blinkThreshold.toStringAsFixed(2),
                        onChanged: (value) {
                          setState(() {
                            _blinkThreshold = value;
                          });
                        },
                      ),
                      const Divider(),
                      const SizedBox(height: 8),

                      // Smile Threshold
                      Text(
                        'Smile Sensitivity (Smile Probability)',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const Text(
                        'Detects a smile when the smiling probability exceeds this threshold.',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Threshold:'),
                          Text(
                            _smileThreshold.toStringAsFixed(2),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Slider(
                        value: _smileThreshold,
                        min: 0.4,
                        max: 0.95,
                        divisions: 11,
                        label: _smileThreshold.toStringAsFixed(2),
                        onChanged: (value) {
                          setState(() {
                            _smileThreshold = value;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _resetSettings,
                      icon: const Icon(Icons.restore),
                      label: const Text('Reset Defaults'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      ),
                      onPressed: _saveSettings,
                      icon: const Icon(Icons.save),
                      label: const Text('Save Settings'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
