/// Narrative content shown in the Lore screen and on the in-game intro.
///
/// All text lives here so localizing or A/B-testing copy doesn't require
/// touching the UI widgets.
class LoreBook {
  LoreBook._();

  static const String tagline = 'A blade-thrower rises from the inferno.';

  static const String prologue =
      "You were a humble carving knife — until the day the Chicken Reckoning came.\n\n"
      "Far below the cosmic farmyard, in a kingdom ruled by puffed-up turkey lords, "
      "the surviving farmers melted their cookware into a single throwing blade and pressed it into your hand.\n\n"
      "Now you climb. From the embered pits of Hell to the cloud-lit halls of Heaven, "
      "every spinning chicken stands between you and the Holy Hen herself. "
      "Land your knives clean. Mind the feathered shields. Crack a golden egg if luck favors you.";

  static const String credits =
      "Crafted with love, feathers and a lot of ricocheted knives. "
      "Bok bok.";

  static const List<LoreLocation> locations = [
    LoreLocation(
      name: 'Hell',
      tagline: 'Where the deep-fryers run forever.',
      body:
          "The first floor of the climb is a furnace. Roasted chickens here are "
          "long past anger and a great deal past death — they spin on their platters out of pure spite. "
          "Watch for the Hell Turkey King: a wild-eyed warbird who has tried to flap his way out of the lava for centuries.",
    ),
    LoreLocation(
      name: 'Dungeon',
      tagline: 'Cold stones, colder hens.',
      body:
          "Stone corridors lit by sputtering torches. The chicken garrisons posted here "
          "wear plate vests and recite drill chants in a language older than feed. "
          "Their captain — the Iron Captain — paces somewhere in the dark, waiting.",
    ),
    LoreLocation(
      name: 'Forest',
      tagline: 'Soft moss, sharp beaks.',
      body:
          "Above the dungeon the climb breaks into open green. Camouflaged scouts perch in every birch. "
          "The trees themselves are wary of you. Deep among them, the Queen's Guard — an old, plumed marshal — "
          "still keeps the long oath of the previous dynasty.",
    ),
    LoreLocation(
      name: 'Farm',
      tagline: 'Where it all began.',
      body:
          "Sunlit pastures and gleaming castles. Ordinary chickens roam, until the bell tolls — "
          "then their crowned mother emerges from the keep. The Hen Queen rules here, and she still believes herself unkillable. "
          "Prove her wrong.",
    ),
    LoreLocation(
      name: 'Heaven',
      tagline: 'The top floor.',
      body:
          "Beyond the clouds the chicken sky-court receives you. There are no more enemies after this — "
          "only the Holy Hen, calm and luminous. Beat her and the climb is over. The cycle ends. "
          "(Or so they say.)",
    ),
  ];

  static const List<LoreCharacter> bestiary = [
    LoreCharacter(
      name: 'Roasted Hen',
      bio: 'Already deep-fried, still kicking. Common in Hell.',
    ),
    LoreCharacter(
      name: 'Wattle Hag',
      bio: 'A turkey with hubris. Common in Hell and the Dungeon.',
    ),
    LoreCharacter(
      name: 'Owl-Eyed Recruit',
      bio: 'Fluffy, fearful, surprisingly fast.',
    ),
    LoreCharacter(
      name: 'Dungeon Pikebird',
      bio: 'Carries a halberd. Knows what it’s doing.',
    ),
    LoreCharacter(
      name: 'Hen Queen',
      bio: 'The Farm’s monarch. Crown encrusted with rubies, temper short.',
    ),
    LoreCharacter(
      name: 'Holy Hen',
      bio: 'The final ascension. She does not blink.',
    ),
  ];

  /// One-liner shown right before the very first level starts.
  static const String introOneLiner =
      "From the pits to the heavens — tap to throw. Land clean.";
}

class LoreLocation {
  const LoreLocation({
    required this.name,
    required this.tagline,
    required this.body,
  });
  final String name;
  final String tagline;
  final String body;
}

class LoreCharacter {
  const LoreCharacter({required this.name, required this.bio});
  final String name;
  final String bio;
}
