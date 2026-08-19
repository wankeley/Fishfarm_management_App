class OnboardingTutorial {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final String youtubeVideoId;
  final String category;
  final List<String> keyTakeaways;

  const OnboardingTutorial({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.youtubeVideoId,
    required this.category,
    required this.keyTakeaways,
  });

  static const List<OnboardingTutorial> defaultTutorials = [
    OnboardingTutorial(
      id: 'pond_setup',
      title: 'Pond Setup & Construction',
      subtitle: 'Building optimal environments for catfish & tilapia',
      description: 'Learn how to properly measure, dig, line, and test water quality for earthen, concrete, and tank ponds.',
      youtubeVideoId: 'cn4f5rDBE-g',
      category: 'Setup Guide',
      keyTakeaways: [
        'Select elevated land away from flood plains',
        'Ensure proper depth (1.2m to 1.5m) for thermal stability',
        'Incorporate inlet and outlet drainage systems',
        'Treat and test pH levels before stocking fish',
      ],
    ),
    OnboardingTutorial(
      id: 'feeding_management',
      title: 'Feeding & Nutrition Ratios',
      subtitle: 'Maximizing growth rate and Feed Conversion Ratio (FCR)',
      description: 'Master feeding routines, selecting floating pellets vs sinking feed, and calculating daily body weight percentages.',
      youtubeVideoId: 'GaKGoncJgJk',
      category: 'Feeding Strategy',
      keyTakeaways: [
        'Feed 3-5% of total body mass for fingerlings',
        'Feed twice daily at consistent times (8 AM & 4 PM)',
        'Observe feeding response within 15 minutes to prevent waste',
        'Adjust pellet size as fish grow',
      ],
    ),
    OnboardingTutorial(
      id: 'maintenance_health',
      title: 'Pond Maintenance & Disease Prevention',
      subtitle: 'Keeping water clean and fish disease-free',
      description: 'Understand water aeration, dissolved oxygen levels, clearing waste sediment, and early symptom identification.',
      youtubeVideoId: 'u3rj4nFKlhY',
      category: 'Health & Care',
      keyTakeaways: [
        'Perform 20-30% water exchange weekly for concrete ponds',
        'Monitor Dissolved Oxygen (DO) levels during early mornings',
        'Isolate fish showing lethargy or white spots immediately',
        'Maintain water pH between 6.5 and 8.5',
      ],
    ),
  ];

}
