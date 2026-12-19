import 'package:flutter/material.dart';

import 'models.dart';

const studySubjects = <StudySubject>[
  StudySubject(
    name: 'Mathematics',
    description: 'Algebra, geometry and numbers',
    icon: Icons.calculate_rounded,
    color: Color(0xFF8A4DFF),
  ),
  StudySubject(
    name: 'Physics',
    description: 'Motion, forces and energy',
    icon: Icons.blur_circular_rounded,
    color: Color(0xFF18A9E8),
  ),
  StudySubject(
    name: 'Chemistry',
    description: 'Elements and reactions',
    icon: Icons.science_rounded,
    color: Color(0xFF12C993),
  ),
  StudySubject(
    name: 'Biology',
    description: 'Cells and living things',
    icon: Icons.eco_rounded,
    color: Color(0xFF28C76F),
  ),
  StudySubject(
    name: 'English',
    description: 'Grammar and vocabulary',
    icon: Icons.translate_rounded,
    color: Color(0xFFFFA20A),
  ),
  StudySubject(
    name: 'Social Studies',
    description: 'History and geography',
    icon: Icons.public_rounded,
    color: Color(0xFFE92D55),
  ),
];

Map<String, List<QuizQuestion>> createSampleQuestions() => {
      'Mathematics': [
        const QuizQuestion(
          topic: 'Algebra',
          prompt: 'The roots of x² − 5x + 6 = 0 are:',
          answers: ['1 and 6', '2 and 3', '−2 and −3', '5 and 6'],
          correctIndex: 1,
          explanation: 'Factor the expression: (x − 2)(x − 3) = 0.',
        ),
        const QuizQuestion(
          topic: 'Numbers',
          prompt: 'What is the value of √144?',
          answers: ['11', '12', '14', '16'],
          correctIndex: 1,
          explanation: '12 × 12 = 144, so √144 = 12.',
        ),
        const QuizQuestion(
          topic: 'Trigonometry',
          prompt: 'What is sin 30°?',
          answers: ['1/2', '√2/2', '√3/2', '1'],
          correctIndex: 0,
          explanation: 'The sine of 30° is one half.',
        ),
      ],
      'Physics': [
        const QuizQuestion(
          topic: 'Motion',
          prompt: 'What is the SI unit of speed?',
          answers: ['Kilogram', 'Metre per second', 'Newton', 'Joule'],
          correctIndex: 1,
          explanation: 'Speed is distance divided by time, measured in m/s.',
        ),
        const QuizQuestion(
          topic: 'Forces',
          prompt: 'Which force pulls objects toward Earth?',
          answers: ['Friction', 'Magnetism', 'Gravity', 'Tension'],
          correctIndex: 2,
          explanation: 'Gravity attracts objects with mass toward one another.',
        ),
      ],
      'Chemistry': [
        const QuizQuestion(
          topic: 'Elements',
          prompt: 'What is the chemical symbol for oxygen?',
          answers: ['Ox', 'O', 'Og', 'On'],
          correctIndex: 1,
          explanation: 'O is the chemical symbol for oxygen.',
        ),
        const QuizQuestion(
          topic: 'Atoms',
          prompt: 'Which particle has a negative charge?',
          answers: ['Proton', 'Neutron', 'Electron', 'Nucleus'],
          correctIndex: 2,
          explanation: 'Electrons carry a negative electric charge.',
        ),
      ],
      'Biology': [
        const QuizQuestion(
          topic: 'Cells',
          prompt: 'Which part of a cell contains its genetic material?',
          answers: ['Nucleus', 'Membrane', 'Cytoplasm', 'Wall'],
          correctIndex: 0,
          explanation: 'In most cells, DNA is stored in the nucleus.',
        ),
        const QuizQuestion(
          topic: 'Plants',
          prompt: 'What process do plants use to make food?',
          answers: ['Respiration', 'Digestion', 'Photosynthesis', 'Fermentation'],
          correctIndex: 2,
          explanation: 'Photosynthesis uses light to make sugars from water and carbon dioxide.',
        ),
      ],
      'English': [
        const QuizQuestion(
          topic: 'Grammar',
          prompt: 'Choose the correct sentence:',
          answers: [
            'She go to school.',
            'She goes to school.',
            'She going to school.',
            'She gone to school.',
          ],
          correctIndex: 1,
          explanation: 'In the simple present, “she” takes the verb form “goes.”',
        ),
        const QuizQuestion(
          topic: 'Vocabulary',
          prompt: 'Which word is closest in meaning to “rapid”?',
          answers: ['Quiet', 'Quick', 'Careful', 'Late'],
          correctIndex: 1,
          explanation: '“Rapid” means happening or moving quickly.',
        ),
      ],
      'Social Studies': [
        const QuizQuestion(
          topic: 'Geography',
          prompt: 'What is the largest ocean on Earth?',
          answers: ['Atlantic', 'Indian', 'Arctic', 'Pacific'],
          correctIndex: 3,
          explanation: 'The Pacific Ocean is the largest and deepest ocean.',
        ),
        const QuizQuestion(
          topic: 'History',
          prompt: 'What do historians primarily study?',
          answers: ['Past events', 'Weather patterns', 'Rock formations', 'Space'],
          correctIndex: 0,
          explanation: 'Historians investigate people and events from the past.',
        ),
      ],
    };
