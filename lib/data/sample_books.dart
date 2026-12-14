// Demo books. The admin can load these with one tap from the Admin Panel,
// and visitors can also preview them when the store has not been seeded yet.
// Covers come from the free Open Library covers service. If a cover can't be
// found, the app draws a styled placeholder cover instead.

String _cover(String isbn) =>
    'https://covers.openlibrary.org/b/isbn/$isbn-M.jpg?default=false';

final List<Map<String, dynamic>> sampleBooks = [
  {
    'id': 'pride-and-prejudice',
    'title': 'Pride and Prejudice',
    'author': 'Jane Austen',
    'genre': 'Classics',
    'price': 1150,
    'stock': 40,
    'pages': 432,
    'soldCount': 310,
    'rating': 4.8,
    'ratingCount': 42,
    'isBestseller': true,
    'releaseDate': DateTime(1813, 1, 28),
    'coverUrl': _cover('9780141439518'),
    'description':
        'Elizabeth Bennet is clever, quick to judge and not in a hurry to marry. '
        'When the proud Mr Darcy arrives in town, first impressions go badly '
        'wrong. A witty, warm story about love, family and learning to see '
        'people as they really are.',
  },
  {
    'id': 'nineteen-eighty-four',
    'title': '1984',
    'author': 'George Orwell',
    'genre': 'Classics',
    'price': 1250,
    'stock': 35,
    'pages': 328,
    'soldCount': 420,
    'rating': 4.9,
    'ratingCount': 68,
    'isBestseller': true,
    'releaseDate': DateTime(1949, 6, 8),
    'coverUrl': _cover('9780451524935'),
    'description':
        'Winston Smith works for a government that watches everything and '
        'rewrites the past. A chilling novel about truth, control and the '
        'quiet courage it takes to think for yourself.',
  },
  {
    'id': 'animal-farm',
    'title': 'Animal Farm',
    'author': 'George Orwell',
    'genre': 'Classics',
    'price': 850,
    'stock': 50,
    'pages': 140,
    'soldCount': 260,
    'rating': 4.6,
    'ratingCount': 35,
    'isBestseller': false,
    'releaseDate': DateTime(1945, 8, 17),
    'coverUrl': _cover('9780451526342'),
    'description':
        'The animals of Manor Farm take over and promise equality for all. '
        'A short, sharp fable about power and how easily big ideals can '
        'be bent.',
  },
  {
    'id': 'to-kill-a-mockingbird',
    'title': 'To Kill a Mockingbird',
    'author': 'Harper Lee',
    'genre': 'Fiction',
    'price': 1350,
    'stock': 30,
    'pages': 336,
    'soldCount': 380,
    'rating': 4.9,
    'ratingCount': 54,
    'isBestseller': true,
    'releaseDate': DateTime(1960, 7, 11),
    'coverUrl': _cover('9780061120084'),
    'description':
        'Seen through the eyes of young Scout Finch, a small Southern town is '
        'shaken when her father defends a Black man in court. A moving story '
        'about justice, growing up and doing the right thing.',
  },
  {
    'id': 'the-great-gatsby',
    'title': 'The Great Gatsby',
    'author': 'F. Scott Fitzgerald',
    'genre': 'Classics',
    'price': 950,
    'stock': 25,
    'pages': 180,
    'soldCount': 240,
    'rating': 4.5,
    'ratingCount': 29,
    'isBestseller': false,
    'releaseDate': DateTime(1925, 4, 10),
    'coverUrl': _cover('9780743273565'),
    'description':
        'Jay Gatsby throws the most glamorous parties on Long Island, all for '
        'one person. A short, beautiful novel about wealth, longing and the '
        'American dream.',
  },
  {
    'id': 'the-hobbit',
    'title': 'The Hobbit',
    'author': 'J.R.R. Tolkien',
    'genre': 'Fantasy',
    'price': 1650,
    'stock': 28,
    'pages': 310,
    'soldCount': 350,
    'rating': 4.8,
    'ratingCount': 47,
    'isBestseller': true,
    'releaseDate': DateTime(1937, 9, 21),
    'coverUrl': _cover('9780547928227'),
    'description':
        'Bilbo Baggins likes his quiet hobbit-hole, until a wizard and thirteen '
        'dwarves sweep him into an adventure with trolls, riddles and a '
        'dragon guarding a mountain of gold.',
  },
  {
    'id': 'the-alchemist',
    'title': 'The Alchemist',
    'author': 'Paulo Coelho',
    'genre': 'Fiction',
    'price': 1100,
    'stock': 60,
    'pages': 208,
    'soldCount': 510,
    'rating': 4.7,
    'ratingCount': 63,
    'isBestseller': true,
    'releaseDate': DateTime(1988, 1, 1),
    'coverUrl': _cover('9780062315007'),
    'description':
        'A young shepherd travels from Spain to the Egyptian desert in search '
        'of treasure. A simple, hopeful story about following your dreams '
        'and listening to your heart.',
  },
  {
    'id': 'atomic-habits',
    'title': 'Atomic Habits',
    'author': 'James Clear',
    'genre': 'Self-Help',
    'price': 2200,
    'stock': 45,
    'pages': 320,
    'soldCount': 640,
    'rating': 4.9,
    'ratingCount': 89,
    'isBestseller': true,
    'releaseDate': DateTime(2018, 10, 16),
    'coverUrl': _cover('9780735211292'),
    'description':
        'Small changes, done every day, add up to big results. A practical '
        'guide to building good habits, breaking bad ones and designing a '
        'life that makes the right choice the easy choice.',
  },
  {
    'id': 'deep-work',
    'title': 'Deep Work',
    'author': 'Cal Newport',
    'genre': 'Self-Help',
    'price': 1900,
    'stock': 22,
    'pages': 304,
    'soldCount': 190,
    'rating': 4.6,
    'ratingCount': 24,
    'isBestseller': false,
    'releaseDate': DateTime(2016, 1, 5),
    'coverUrl': _cover('9781455586691'),
    'description':
        'Focused, distraction-free work is becoming rare and more valuable. '
        'Clear rules and examples to help you concentrate better and do your '
        'best work.',
  },
  {
    'id': 'thinking-fast-and-slow',
    'title': 'Thinking, Fast and Slow',
    'author': 'Daniel Kahneman',
    'genre': 'Psychology',
    'price': 2450,
    'stock': 18,
    'pages': 512,
    'soldCount': 220,
    'rating': 4.7,
    'ratingCount': 31,
    'isBestseller': false,
    'releaseDate': DateTime(2011, 10, 25),
    'coverUrl': _cover('9780374533557'),
    'description':
        'Our minds use two systems: one fast and emotional, one slow and '
        'careful. A famous look at why we make the choices we do, and how to '
        'spot our own mistakes.',
  },
  {
    'id': 'sapiens',
    'title': 'Sapiens',
    'author': 'Yuval Noah Harari',
    'genre': 'History',
    'price': 2600,
    'stock': 26,
    'pages': 464,
    'soldCount': 470,
    'rating': 4.8,
    'ratingCount': 58,
    'isBestseller': true,
    'releaseDate': DateTime(2015, 2, 10),
    'coverUrl': _cover('9780062316097'),
    'description':
        'How did a simple ape become the ruler of the planet? A lively tour of '
        'human history, from the first humans to money, empires and science.',
  },
  {
    'id': 'a-brief-history-of-time',
    'title': 'A Brief History of Time',
    'author': 'Stephen Hawking',
    'genre': 'Science',
    'price': 1750,
    'stock': 20,
    'pages': 212,
    'soldCount': 205,
    'rating': 4.7,
    'ratingCount': 27,
    'isBestseller': false,
    'releaseDate': DateTime(1988, 4, 1),
    'coverUrl': _cover('9780553380163'),
    'description':
        'Black holes, the Big Bang and the nature of time, explained for '
        'everyone. A classic of popular science that makes big questions '
        'feel close.',
  },
  {
    'id': 'the-da-vinci-code',
    'title': 'The Da Vinci Code',
    'author': 'Dan Brown',
    'genre': 'Mystery',
    'price': 1450,
    'stock': 33,
    'pages': 489,
    'soldCount': 300,
    'rating': 4.5,
    'ratingCount': 38,
    'isBestseller': false,
    'releaseDate': DateTime(2003, 3, 18),
    'coverUrl': _cover('9780307474278'),
    'description':
        'A murder in the Louvre leads a professor and a code-breaker on a '
        'race through Paris and London, solving puzzles hidden in famous art.',
  },
  {
    'id': 'project-hail-mary',
    'title': 'Project Hail Mary',
    'author': 'Andy Weir',
    'genre': 'Science Fiction',
    'price': 2350,
    'stock': 24,
    'pages': 496,
    'soldCount': 280,
    'rating': 4.9,
    'ratingCount': 51,
    'isBestseller': true,
    'releaseDate': DateTime(2021, 5, 4),
    'coverUrl': _cover('9780593135204'),
    'description':
        'A science teacher wakes up alone on a spaceship with no memory, and '
        'the fate of Earth in his hands. Funny, clever and full of heart.',
  },
  {
    'id': 'tomorrow-and-tomorrow',
    'title': 'Tomorrow, and Tomorrow, and Tomorrow',
    'author': 'Gabrielle Zevin',
    'genre': 'Fiction',
    'price': 2100,
    'stock': 15,
    'pages': 416,
    'soldCount': 150,
    'rating': 4.6,
    'ratingCount': 22,
    'isBestseller': false,
    'releaseDate': DateTime(2022, 7, 5),
    'coverUrl': _cover('9780593321201'),
    'description':
        'Two friends build video games together over thirty years. A story of '
        'friendship, creativity and the worlds we make with the people we love.',
  },
  {
    'id': 'fourth-wing',
    'title': 'Fourth Wing',
    'author': 'Rebecca Yarros',
    'genre': 'Fantasy',
    'price': 2800,
    'stock': 20,
    'pages': 528,
    'soldCount': 330,
    'rating': 4.7,
    'ratingCount': 44,
    'isBestseller': true,
    'releaseDate': DateTime(2023, 5, 2),
    'coverUrl': _cover('9781649374042'),
    'description':
        'Violet is pushed into a deadly war college where students bond with '
        'dragons, or die trying. Fast, romantic and full of action.',
  },
  {
    'id': 'the-women',
    'title': 'The Women',
    'author': 'Kristin Hannah',
    'genre': 'Historical Fiction',
    'price': 2700,
    'stock': 14,
    'pages': 480,
    'soldCount': 175,
    'rating': 4.8,
    'ratingCount': 26,
    'isBestseller': false,
    'releaseDate': DateTime(2024, 2, 6),
    'coverUrl': _cover('9781250178633'),
    'description':
        'A young nurse goes to Vietnam and comes home to a country that does '
        'not want to hear her story. A powerful novel about courage and being '
        'seen.',
  },
  {
    'id': 'james',
    'title': 'James',
    'author': 'Percival Everett',
    'genre': 'Historical Fiction',
    'price': 2500,
    'stock': 12,
    'pages': 320,
    'soldCount': 120,
    'rating': 4.7,
    'ratingCount': 19,
    'isBestseller': false,
    'releaseDate': DateTime(2024, 3, 19),
    'coverUrl': _cover('9780385550369'),
    'description':
        'A famous American adventure, retold by the enslaved man Jim. Sharp, '
        'funny and deeply moving.',
  },
  {
    'id': 'dune',
    'title': 'Dune',
    'author': 'Frank Herbert',
    'genre': 'Science Fiction',
    'price': 2400,
    'stock': 27,
    'pages': 688,
    'soldCount': 395,
    'rating': 4.8,
    'ratingCount': 56,
    'isBestseller': true,
    'releaseDate': DateTime(1965, 8, 1),
    'coverUrl': _cover('9780441172719'),
    'description':
        'On the desert planet Arrakis, young Paul Atreides must survive political '
        'betrayal, giant sandworms and an ancient destiny that could reshape '
        'the universe.',
  },
  {
    'id': 'the-kite-runner',
    'title': 'The Kite Runner',
    'author': 'Khaled Hosseini',
    'genre': 'Fiction',
    'price': 1550,
    'stock': 38,
    'pages': 371,
    'soldCount': 430,
    'rating': 4.9,
    'ratingCount': 72,
    'isBestseller': true,
    'releaseDate': DateTime(2003, 5, 29),
    'coverUrl': _cover('9781594631931'),
    'description':
        'An unforgettable story of friendship, guilt and redemption set against '
        'the changing backdrop of Kabul. Amir returns decades later to right '
        'a childhood wrong.',
  },
  {
    'id': 'a-thousand-splendid-suns',
    'title': 'A Thousand Splendid Suns',
    'author': 'Khaled Hosseini',
    'genre': 'Fiction',
    'price': 1600,
    'stock': 32,
    'pages': 384,
    'soldCount': 340,
    'rating': 4.9,
    'ratingCount': 61,
    'isBestseller': false,
    'releaseDate': DateTime(2007, 5, 22),
    'coverUrl': _cover('9781594483851'),
    'description':
        'Two generations of Afghan women are brought together by war, loss and '
        'fierce resilience. A deeply moving portrait of love and endurance.',
  },
  {
    'id': 'psychology-of-money',
    'title': 'The Psychology of Money',
    'author': 'Morgan Housel',
    'genre': 'Business',
    'price': 1850,
    'stock': 42,
    'pages': 256,
    'soldCount': 485,
    'rating': 4.8,
    'ratingCount': 64,
    'isBestseller': true,
    'releaseDate': DateTime(2020, 9, 8),
    'coverUrl': _cover('9780857197689'),
    'description':
        'Doing well with money has little to do with how smart you are and '
        'everything to do with how you behave. Nineteen short stories exploring '
        'greed, patience and wealth.',
  },
  {
    'id': 'zero-to-one',
    'title': 'Zero to One',
    'author': 'Peter Thiel',
    'genre': 'Business',
    'price': 1700,
    'stock': 19,
    'pages': 224,
    'soldCount': 215,
    'rating': 4.5,
    'ratingCount': 28,
    'isBestseller': false,
    'releaseDate': DateTime(2014, 9, 16),
    'coverUrl': _cover('9780804139298'),
    'description':
        'Notes on startups, innovation and building the future. Why creating '
        'something genuinely new beats copying what already exists.',
  },
  {
    'id': 'educated',
    'title': 'Educated',
    'author': 'Tara Westover',
    'genre': 'Biography',
    'price': 2050,
    'stock': 23,
    'pages': 352,
    'soldCount': 290,
    'rating': 4.8,
    'ratingCount': 46,
    'isBestseller': false,
    'releaseDate': DateTime(2018, 2, 20),
    'coverUrl': _cover('9780399590504'),
    'description':
        'Born to survivalists in the mountains of Idaho, Tara Westover sets '
        'foot in a classroom for the first time at seventeen and goes on to '
        'earn a PhD from Cambridge.',
  },
  {
    'id': 'steve-jobs',
    'title': 'Steve Jobs',
    'author': 'Walter Isaacson',
    'genre': 'Biography',
    'price': 2650,
    'stock': 16,
    'pages': 656,
    'soldCount': 255,
    'rating': 4.7,
    'ratingCount': 37,
    'isBestseller': false,
    'releaseDate': DateTime(2011, 10, 24),
    'coverUrl': _cover('9781451648539'),
    'description':
        'Based on more than forty interviews with Steve Jobs and over a hundred '
        'people around him, an unvarnished look at the creative force behind '
        'Apple and Pixar.',
  },
  {
    'id': 'the-silent-patient',
    'title': 'The Silent Patient',
    'author': 'Alex Michaelides',
    'genre': 'Mystery',
    'price': 1650,
    'stock': 29,
    'pages': 336,
    'soldCount': 360,
    'rating': 4.6,
    'ratingCount': 49,
    'isBestseller': false,
    'releaseDate': DateTime(2019, 2, 5),
    'coverUrl': _cover('9781250301697'),
    'description':
        'Alicia Berenson shoots her husband five times and never speaks another '
        'word. A criminal psychotherapist becomes obsessed with uncovering her '
        'secret.',
  },
  {
    'id': 'book-lovers',
    'title': 'Book Lovers',
    'author': 'Emily Henry',
    'genre': 'Romance',
    'price': 1500,
    'stock': 21,
    'pages': 384,
    'soldCount': 230,
    'rating': 4.6,
    'ratingCount': 33,
    'isBestseller': false,
    'releaseDate': DateTime(2022, 5, 3),
    'coverUrl': _cover('9780593334836'),
    'description':
        'Cutthroat literary agent Nora Stephens keeps bumping into brooding '
        'editor Charlie Lastra in a small town straight out of a romance novel. '
        'Sharp banter and undeniable chemistry.',
  },
  {
    'id': 'cosmos',
    'title': 'Cosmos',
    'author': 'Carl Sagan',
    'genre': 'Science',
    'price': 1950,
    'stock': 17,
    'pages': 384,
    'soldCount': 245,
    'rating': 4.9,
    'ratingCount': 41,
    'isBestseller': false,
    'releaseDate': DateTime(1980, 10, 12),
    'coverUrl': _cover('9780345539434'),
    'description':
        'A poetic journey through space, time and human curiosity. Carl Sagan '
        'connects the evolution of stars with the story of human discovery.',
  },
  {
    'id': 'the-midnight-library',
    'title': 'The Midnight Library',
    'author': 'Matt Haig',
    'genre': 'Fiction',
    'price': 1550,
    'stock': 34,
    'pages': 304,
    'soldCount': 375,
    'rating': 4.5,
    'ratingCount': 52,
    'isBestseller': false,
    'releaseDate': DateTime(2020, 8, 13),
    'coverUrl': _cover('9780525559474'),
    'description':
        'Between life and death there is a library where every book gives you '
        'a chance to try another life you could have lived. A warm reminder of '
        'what makes life worth living.',
  },
  {
    'id': 'mans-search-for-meaning',
    'title': "Man's Search for Meaning",
    'author': 'Viktor E. Frankl',
    'genre': 'Psychology',
    'price': 1300,
    'stock': 4,
    'pages': 184,
    'soldCount': 325,
    'rating': 4.9,
    'ratingCount': 67,
    'isBestseller': false,
    'releaseDate': DateTime(1946, 1, 1),
    'coverUrl': _cover('9780807014271'),
    'description':
        'A psychiatrist reflects on surviving Nazi concentration camps and '
        'how finding purpose can carry human beings through the darkest times.',
  },
];
