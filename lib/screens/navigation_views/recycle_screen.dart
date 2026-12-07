import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:google_fonts/google_fonts.dart';

class _RecyclingGuide {
  final String title;
  final IconData icon;
  final Color color;
  final String description;
  final List<String> examples;
  final List<String> steps;
  final List<String> avoid;

  const _RecyclingGuide({
    required this.title,
    required this.icon,
    required this.color,
    required this.description,
    required this.examples,
    required this.steps,
    required this.avoid,
  });
}

class RecycleScreen extends StatelessWidget {
  const RecycleScreen({super.key});

  static const _guides = [
    _RecyclingGuide(
      title: 'Plastic',
      icon: Icons.local_drink_outlined,
      color: Colors.blue,
      description: 'Sort clean plastic packaging for recycling where accepted.',
      examples: ['Bottles', 'Food containers', 'Clean plastic packaging'],
      steps: [
        'Empty and rinse containers to remove food or liquid.',
        'Separate plastic from paper, glass, and metal.',
        'Keep plastic bags and films separate; many programs do not accept them.',
      ],
      avoid: ['Chemical containers', 'Plastic mixed with food waste'],
    ),
    _RecyclingGuide(
      title: 'Paper',
      icon: Icons.description_outlined,
      color: Colors.indigo,
      description: 'Keep paper and cardboard clean and dry.',
      examples: ['Newspapers', 'Office paper', 'Cardboard boxes'],
      steps: [
        'Remove food, plastic wrapping, and other non-paper materials.',
        'Flatten boxes to save space.',
        'Keep paper dry and place it in a separate collection bag.',
      ],
      avoid: ['Greasy or food-soiled paper', 'Wax-coated paper', 'Tissues'],
    ),
    _RecyclingGuide(
      title: 'Organic',
      icon: Icons.eco_outlined,
      color: Colors.green,
      description: 'Turn suitable food and garden waste into compost.',
      examples: ['Fruit and vegetable scraps', 'Leaves', 'Grass clippings'],
      steps: [
        'Collect organic waste separately from other rubbish.',
        'Add it to a compost bin or use an organic collection service.',
        'Keep the compost balanced with both green and dry plant material.',
      ],
      avoid: ['Plastic bags', 'Glass or metal', 'Chemicals'],
    ),
    _RecyclingGuide(
      title: 'Metal',
      icon: Icons.hardware_outlined,
      color: Colors.blueGrey,
      description:
          'Recycle clean metal cans and scrap through an accepted collector.',
      examples: ['Aluminium cans', 'Steel food tins', 'Clean metal offcuts'],
      steps: [
        'Empty and rinse cans.',
        'Keep metal separate from other materials.',
        'Take sharp or bulky scrap to an appropriate collection point.',
      ],
      avoid: [
        'Pressurised gas cylinders',
        'Batteries',
        'Containers with chemicals',
      ],
    ),
    _RecyclingGuide(
      title: 'Glass',
      icon: Icons.wine_bar_outlined,
      color: Colors.teal,
      description:
          'Reuse glass jars or send accepted glass to a glass collector.',
      examples: ['Glass bottles', 'Food jars'],
      steps: [
        'Empty and rinse bottles and jars.',
        'Keep glass in a sturdy, separate container to prevent breakage.',
        'Check with your local collector which glass types they accept.',
      ],
      avoid: [
        'Broken glass in loose bags',
        'Mirrors',
        'Ceramics or light bulbs',
      ],
    ),
    _RecyclingGuide(
      title: 'E-Waste',
      icon: Icons.devices_other_outlined,
      color: Colors.deepPurple,
      description: 'Electronics need specialist repair, reuse, or recycling.',
      examples: ['Mobile phones', 'Computers', 'Cables and small appliances'],
      steps: [
        'If safe, remove personal data and accounts from devices.',
        'Donate or repair working electronics where possible.',
        'Take unwanted electronics to a designated e-waste collection point.',
      ],
      avoid: ['Putting electronics in household rubbish', 'Opening batteries'],
    ),
    _RecyclingGuide(
      title: 'Textiles',
      icon: Icons.checkroom_outlined,
      color: Colors.pink,
      description: 'Extend the life of clothing and household fabrics.',
      examples: ['Clothing', 'Towels', 'Bedsheets'],
      steps: [
        'Donate clean, wearable items for reuse.',
        'Repair or repurpose worn fabric when practical.',
        'Ask a local textile collector about damaged fabric.',
      ],
      avoid: ['Wet or mouldy fabric in donation bags'],
    ),
    _RecyclingGuide(
      title: 'Hazardous',
      icon: Icons.warning_amber_outlined,
      color: Colors.red,
      description:
          'Keep hazardous materials out of household recycling and rubbish.',
      examples: [
        'Batteries',
        'Paints and solvents',
        'Pesticides and chemicals',
      ],
      steps: [
        'Keep products in their original, labelled containers.',
        'Do not pour chemicals into drains or onto the ground.',
        'Contact your local authority or a specialist collection point for safe disposal.',
      ],
      avoid: [
        'Mixing chemicals',
        'Burning hazardous waste',
        'Putting it in regular bins',
      ],
    ),
    _RecyclingGuide(
      title: 'General Waste',
      icon: Icons.delete_outline,
      color: Colors.grey,
      description:
          'Use general waste only for items that cannot be reused or sorted.',
      examples: ['Contaminated packaging', 'Non-recyclable mixed materials'],
      steps: [
        'Check whether the item can be reused, repaired, or recycled first.',
        'Bag remaining waste securely for your scheduled collection.',
        'Keep it separate from recyclable and hazardous materials.',
      ],
      avoid: ['Batteries', 'Electronics', 'Chemicals or medical waste'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "Recycling Guide",
          style: GoogleFonts.nunito(
            color: colors.onSurface,
            fontWeight: FontWeight.w700,
            fontSize: 24,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: Icon(Icons.search, color: AppColors.orange),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.orange,
                    AppColors.orange.withValues(alpha: 0.7),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.orange.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.recycling,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Recycle Right",
                              style: GoogleFonts.nunito(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              "Help save the environment",
                              style: GoogleFonts.nunito(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Learn what materials can be recycled and how to properly dispose of them.",
                    style: GoogleFonts.nunito(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Recycling Categories
            Text(
              "Recycling Categories",
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 12),

            // Category guide buttons
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.15,
              children: _guides.map((guide) {
                return _buildCategoryButton(context, guide);
              }).toList(),
            ),

            const SizedBox(height: 24),

            // Tips Section
            Text(
              "Quick Tips",
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 12),

            _buildTipCard(
              context: context,
              number: "01",
              title: "Rinse Before Recycling",
              description:
                  "Clean containers to avoid contamination and ensure proper recycling.",
            ),
            _buildTipCard(
              context: context,
              number: "02",
              title: "Separate Materials",
              description:
                  "Sort your waste into correct categories for efficient recycling.",
            ),
            _buildTipCard(
              context: context,
              number: "03",
              title: "Reduce & Reuse",
              description:
                  "Try to reduce waste and reuse items whenever possible.",
            ),
            _buildTipCard(
              context: context,
              number: "04",
              title: "Know Your Symbols",
              description:
                  "Learn recycling symbols to identify recyclable materials.",
            ),

            const SizedBox(height: 24),

            // Stats Section
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha: 0.08),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem(
                    context: context,
                    icon: Icons.recycling,
                    value: "72%",
                    label: "Recycled",
                    color: Colors.green,
                  ),
                  Container(width: 1, height: 40, color: Colors.grey[200]),
                  _buildStatItem(
                    context: context,
                    icon: Icons.eco,
                    value: "150kg",
                    label: "Waste Saved",
                    color: AppColors.orange,
                  ),
                  Container(width: 1, height: 40, color: Colors.grey[200]),
                  _buildStatItem(
                    context: context,
                    icon: Icons.people,
                    value: "2.5k",
                    label: "Active Users",
                    color: Colors.blue,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryButton(BuildContext context, _RecyclingGuide guide) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => _RecyclingGuideDetailScreen(guide: guide),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: guide.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(guide.icon, color: guide.color, size: 24),
              ),
              const SizedBox(height: 10),
              Text(
                guide.title,
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Text(
                    'View guide',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkGreen,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 15,
                    color: AppColors.darkGreen,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTipCard({
    required BuildContext context,
    required String number,
    required String title,
    required String description,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                number,
                style: GoogleFonts.nunito(
                  color: AppColors.orange,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                Text(
                  description,
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: colors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required BuildContext context,
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.nunito(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: colors.onSurface,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 11,
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _RecyclingGuideDetailScreen extends StatelessWidget {
  final _RecyclingGuide guide;

  const _RecyclingGuideDetailScreen({required this.guide});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          guide.title,
          style: GoogleFonts.nunito(
            color: colors.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: guide.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Icon(guide.icon, size: 36, color: guide.color),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      guide.description,
                      style: GoogleFonts.nunito(
                        fontSize: 15,
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildGuideSection(
              context: context,
              title: 'Common examples',
              icon: Icons.category_outlined,
              items: guide.examples,
            ),
            const SizedBox(height: 20),
            _buildGuideSection(
              context: context,
              title: 'How to recycle',
              icon: Icons.check_circle_outline,
              items: guide.steps,
              numbered: true,
            ),
            const SizedBox(height: 20),
            _buildGuideSection(
              context: context,
              title: 'Keep these out',
              icon: Icons.do_not_disturb_alt_outlined,
              items: guide.avoid,
            ),
            const SizedBox(height: 24),
            Text(
              'Collection options vary by area. Check with your local collection service if you are unsure.',
              style: GoogleFonts.nunito(
                fontSize: 13,
                height: 1.4,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuideSection({
    required BuildContext context,
    required String title,
    required IconData icon,
    required List<String> items,
    bool numbered = false,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AppColors.darkGreen, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: GoogleFonts.nunito(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...items.indexed.map((entry) {
          final (index, item) = entry;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  numbered ? '${index + 1}.' : '\u2022',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkGreen,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item,
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      height: 1.4,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
