const _generic = [
  'Need inspection',
  'Not working properly',
  'Installation needed',
  'Regular maintenance',
];

const _problemsByCategory = <String, List<String>>{
  'ac-repair': [
    'AC not cooling',
    'Water leaking from AC',
    'AC making noise',
    'Gas refill needed',
    'AC service / cleaning',
    'AC not turning on',
  ],
  'appliances': [
    'Washing machine not working',
    'Fridge not cooling',
    'Microwave not heating',
    'Water purifier issue',
    'Geyser not heating',
    'TV not working',
  ],
  'babysitter': [
    'Daytime care',
    'Night care',
    'Newborn care',
    'After-school care',
    'Occasional / event care',
  ],
  'carpenter': [
    'Door / window repair',
    'Furniture repair',
    'Furniture assembly',
    'Lock or hinge issue',
    'Wardrobe / shelf fitting',
  ],
  'cleaner': [
    'Full home cleaning',
    'Kitchen deep cleaning',
    'Bathroom cleaning',
    'Sofa / carpet cleaning',
    'Post-construction cleaning',
  ],
  'driver': [
    'Local trip',
    'Outstation trip',
    'Airport drop / pickup',
    'Full-day driver',
  ],
  'electrician': [
    'Switch / socket not working',
    'Fan not working',
    'Power fluctuation / short circuit',
    'MCB / fuse tripping',
    'Light or tube fitting',
    'Wiring work',
  ],
  'gardener': [
    'Lawn mowing',
    'Plant trimming',
    'Garden setup',
    'Plant disease / pests',
    'Regular garden upkeep',
  ],
  'mechanic': [
    'Vehicle not starting',
    'Brake problem',
    'Flat tyre / puncture',
    'Battery issue',
    'General service',
    'Engine noise',
  ],
  'painter': [
    'Full house painting',
    'Single room painting',
    'Wall damp / seepage',
    'Touch-up work',
    'Wood / grill polish',
  ],
  'pest-control': [
    'Cockroaches',
    'Termites',
    'Bed bugs',
    'Mosquitoes',
    'Rats / rodents',
    'Ants',
  ],
  'plumber': [
    'Tap leaking',
    'Pipe leakage',
    'Blocked drain',
    'Toilet / flush issue',
    'Low water pressure',
    'Water tank / motor issue',
  ],
  'security': [
    'Night guard',
    'Event security',
    'CCTV installation',
    'Society / shop guard',
  ],
  'tailor': [
    'Stitch new clothes',
    'Alterations',
    'Blouse / suit stitching',
    'Repair / mending',
  ],
};

/// Common problems for a catalogue category id, so customers can tap instead of type.
List<String> commonProblemsFor(String categoryId) =>
    _problemsByCategory[categoryId] ?? _generic;
