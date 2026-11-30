import 'package:hairline_icons_flutter/catalog.dart';
import 'package:hairline_icons_flutter/hairline_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const GalleryApp());

/// Example app: a searchable gallery of every Hairline icon.
class GalleryApp extends StatelessWidget {
  /// Creates the gallery app.
  const GalleryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hairline Icons',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const GalleryPage(),
    );
  }
}

/// Grid of icons with search, size and variant controls.
class GalleryPage extends StatefulWidget {
  /// Creates the gallery page.
  const GalleryPage({super.key});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  static const _sizes = [16.0, 20.0, 24.0, 32.0, 48.0];

  String _query = '';
  double _size = 24;
  HairlineIconVariant _variant = HairlineIconVariant.outline;
  final Set<String> _active = {};

  List<MapEntry<String, HairlineIconData>> get _visible {
    final query = _query.trim().toLowerCase();
    final entries = hairlineIconCatalog.entries;
    if (query.isEmpty) return entries.toList();
    return entries.where((e) => e.key.contains(query)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final icons = _visible;
    return Scaffold(
      appBar: AppBar(
        title: Text('Hairline Icons · ${icons.length}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: _Toolbar(
            size: _size,
            sizes: _sizes,
            variant: _variant,
            onQuery: (value) => setState(() => _query = value),
            onSize: (value) => setState(() => _size = value),
            onVariant: (value) => setState(() => _variant = value),
          ),
        ),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 112,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemCount: icons.length,
        itemBuilder: (context, index) {
          final MapEntry(key: name, value: icon) = icons[index];
          // Tapping flips the tile away from the selected variant, animated.
          final toggled = _active.contains(name);
          final solid = _variant == HairlineIconVariant.solid;
          return _IconTile(
            name: name,
            icon: icon,
            size: _size,
            active: toggled != solid,
            onTap: () => setState(() {
              if (!_active.remove(name)) _active.add(name);
            }),
          );
        },
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.size,
    required this.sizes,
    required this.variant,
    required this.onQuery,
    required this.onSize,
    required this.onVariant,
  });

  final double size;
  final List<double> sizes;
  final HairlineIconVariant variant;
  final ValueChanged<String> onQuery;
  final ValueChanged<double> onSize;
  final ValueChanged<HairlineIconVariant> onVariant;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Column(
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search icons',
              prefixIcon: Padding(
                padding: EdgeInsets.all(12),
                child: HairlineIcon(HairlineIcons.search, size: 20),
              ),
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: onQuery,
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                SegmentedButton<HairlineIconVariant>(
                  segments: const [
                    ButtonSegment(
                      value: HairlineIconVariant.outline,
                      label: Text('Outline'),
                    ),
                    ButtonSegment(
                      value: HairlineIconVariant.solid,
                      label: Text('Solid'),
                    ),
                  ],
                  selected: {variant},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => onVariant(s.single),
                ),
                const SizedBox(width: 12),
                SegmentedButton<double>(
                  segments: [
                    for (final s in sizes)
                      ButtonSegment(value: s, label: Text('${s.toInt()}')),
                  ],
                  selected: {size},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => onSize(s.single),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.name,
    required this.icon,
    required this.size,
    required this.active,
    required this.onTap,
  });

  final String name;
  final HairlineIconData icon;
  final double size;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: name,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              HairlineIcon(
                icon,
                size: size,
                active: active,
                color: scheme.onSurface,
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
