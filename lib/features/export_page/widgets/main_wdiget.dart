import 'package:flutter/material.dart';
import '../services/resolution.dart';

/// Export format options
enum ExportFormat {
  png,
  jpg,
  json,
  deepzoom,
}

extension ExportFormatExtension on ExportFormat {
  String get name {
    switch (this) {
      case ExportFormat.png:
        return 'PNG';
      case ExportFormat.jpg:
        return 'JPG';
      case ExportFormat.json:
        return 'JSON';
      case ExportFormat.deepzoom:
        return 'DeepZoom';
    }
  }

  String get extension {
    switch (this) {
      case ExportFormat.png:
        return 'png';
      case ExportFormat.jpg:
        return 'jpg';
      case ExportFormat.json:
        return 'json';
      case ExportFormat.deepzoom:
        return 'dzi';
    }
  }
}

/// Main export widget
class ExportMainWidget extends StatefulWidget {
  final List<ExportResolution> resolutions;
  final double aspectRatio;
  final Function(ExportFormat format, ExportResolution resolution) onExport;

  const ExportMainWidget({
    super.key,
    required this.resolutions,
    required this.aspectRatio,
    required this.onExport,
  });

  @override
  State<ExportMainWidget> createState() => _ExportMainWidgetState();
}

class _ExportMainWidgetState extends State<ExportMainWidget> {
  ExportFormat _selectedFormat = ExportFormat.png;
  ExportResolution? _selectedResolution;
  int _jpgQuality = 95;

  @override
  void initState() {
    super.initState();
    // Select first resolution by default
    if (widget.resolutions.isNotEmpty) {
      _selectedResolution = widget.resolutions.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Format selection
          Text(
            'Export Format',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ExportFormat.values.map((format) {
              final isSelected = _selectedFormat == format;
              return ChoiceChip(
                label: Text(format.name),
                selected: isSelected,
                onSelected: (selected) {
                  if (selected) {
                    setState(() {
                      _selectedFormat = format;
                    });
                  }
                },
                selectedColor: colors.primaryContainer,
                labelStyle: TextStyle(
                  color: isSelected
                      ? colors.onPrimaryContainer
                      : colors.onSurface,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // JPG Quality (only for JPG format)
          if (_selectedFormat == ExportFormat.jpg) ...[
            Text(
              'Quality: $_jpgQuality%',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            Slider(
              value: _jpgQuality.toDouble(),
              min: 1,
              max: 100,
              divisions: 99,
              label: '$_jpgQuality%',
              onChanged: (value) {
                setState(() {
                  _jpgQuality = value.round();
                });
              },
            ),
            const SizedBox(height: 16),
          ],

          // Resolution selection
          Text(
            'Resolution',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.resolutions.length,
            itemBuilder: (context, index) {
              final resolution = widget.resolutions[index];
              final isSelected = _selectedResolution == resolution;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                color: isSelected
                    ? colors.primaryContainer
                    : colors.surfaceContainerHighest,
                child: ListTile(
                  title: Text(
                    resolution.label,
                    style: TextStyle(
                      color: isSelected
                          ? colors.onPrimaryContainer
                          : colors.onSurface,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  subtitle: Text(
                    '${resolution.width}×${resolution.height} • ${resolution.megapixels.toStringAsFixed(1)} MP',
                    style: TextStyle(
                      color: isSelected
                          ? colors.onPrimaryContainer.withOpacity(0.7)
                          : colors.onSurface.withOpacity(0.7),
                    ),
                  ),
                  trailing: isSelected
                      ? Icon(
                          Icons.check_circle,
                          color: colors.onPrimaryContainer,
                        )
                      : null,
                  onTap: () {
                    setState(() {
                      _selectedResolution = resolution;
                    });
                  },
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          // Export button
          ElevatedButton.icon(
            onPressed: _selectedResolution == null
                ? null
                : () {
                    widget.onExport(_selectedFormat, _selectedResolution!);
                  },
            icon: const Icon(Icons.download),
            label: const Text('Export'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

