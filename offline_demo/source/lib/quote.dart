import 'package:remind/offline.dart';
import 'package:flutter/widgets.dart';
import 'package:ionicons/ionicons.dart';

class Quote {
  final String text;
  final String author;
  final IconData icon;

  const Quote({
    required this.text,
    this.author = "Unknown",
    this.icon = Ionicons.sparkles_outline,
  });

  static List<Quote> get quotes => motivationalQuotes;
}

const List<Quote> motivationalQuotes = [
  Quote(
    text: "Self-care is how you take your power back.",
    author: "Lalah Delia",
    icon: Ionicons.fitness_outline,
  ),
  Quote(
    text:
        "You don't have to control your thoughts. You just have to stop letting them control you.",
    author: "Dan Millman",
    icon: Ionicons.happy_outline,
  ),
  Quote(
    text:
        "Your mental health is a priority. Your happiness is an essential. Your self-care is a necessity.",
    author: "Unknown",
    icon: Ionicons.leaf_outline,
  ),
  Quote(
    text:
        "It is okay to be a glowstick, sometimes we need to break before we shine.",
    author: "Unknown",
    icon: Ionicons.bulb_outline,
  ),
  Quote(
    text: "Deep breathing is our body's love language.",
    author: "Unknown",
    icon: Ionicons.leaf_outline,
  ),
  Quote(
    text:
        "You are not your illness. You have an individual story to tell. You have a name, a history, a personality.",
    author: "Julian Seifter",
    icon: Ionicons.book_outline,
  ),
  Quote(
    text: "Healing takes time, and asking for help is a courageous step.",
    author: "Unknown",
    icon: Ionicons.people_outline,
  ),
  Quote(
    text: "Sometimes the most productive thing you can do is relax.",
    author: "Mark Black",
    icon: Ionicons.bed_outline,
  ),
  Quote(
    text: "What you don't need is to be perfect. What you need is to be whole.",
    author: "Unknown",
    icon: Ionicons.extension_puzzle_outline,
  ),
  Quote(
    text:
        "Your feelings are valid. You are allowed to feel whatever you need to feel.",
    author: "Unknown",
    icon: Ionicons.water_outline,
  ),

  // --- SUCCESS & AMBITION ---
  Quote(
    text: "The way to get started is to quit talking and begin doing.",
    author: "Walt Disney",
    icon: Ionicons.rocket_outline,
  ),
  Quote(
    text:
        "Success is not final, failure is not fatal, it is the courage to continue that counts.",
    author: "Winston Churchill",
    icon: Ionicons.trophy_outline,
  ),
  Quote(
    text: "Don't count the days, make the days count.",
    author: "Muhammad Ali",
    icon: Ionicons.calendar_outline,
  ),
  Quote(
    text: "I find that the harder I work, the more luck I seem to have.",
    author: "Thomas Jefferson",
    icon: Ionicons.leaf_outline,
  ),
  Quote(
    text:
        "Success usually comes to those who are too busy to be looking for it.",
    author: "Henry David Thoreau",
    icon: Ionicons.briefcase_outline,
  ),
  Quote(
    text: "Opportunities don't happen. You create them.",
    author: "Chris Grosser",
    icon: Ionicons.construct_outline,
  ),
  Quote(
    text: "Stop chasing the money and start chasing the passion.",
    author: "Tony Hsieh",
    icon: Ionicons.flame_outline,
  ),
  Quote(
    text: "Doubt kills more dreams than failure ever will.",
    author: "Suzy Kassem",
    icon: Ionicons.shield_outline,
  ),
  Quote(
    text: "The secret of success is to do the common thing uncommonly well.",
    author: "John D. Rockefeller Jr.",
    icon: Ionicons.star_outline,
  ),
  Quote(
    text: "Don't be afraid to give up the good to go for the great.",
    author: "John D. Rockefeller",
    icon: Ionicons.trending_up_outline,
  ),
  Quote(
    text: "Action is the foundational key to all success.",
    author: "Pablo Picasso",
    icon: Ionicons.key_outline,
  ),

  // --- MINDSET & PERSPECTIVE ---
  Quote(
    text:
        "Your talent determines what you can do. Your motivation determines how much you are willing to do.",
    author: "Lou Holtz",
    icon: Ionicons.happy_outline,
  ),
  Quote(
    text: "Whether you think you can or you think you can't, you're right.",
    author: "Henry Ford",
    icon: Ionicons.bulb_outline,
  ),
  Quote(
    text:
        "The only limit to our realization of tomorrow will be our doubts of today.",
    author: "Franklin D. Roosevelt",
    icon: Ionicons.sunny_outline,
  ),
  Quote(
    text: "It's not whether you get knocked down, it's whether you get up.",
    author: "Vince Lombardi",
    icon: Ionicons.fitness_outline,
  ),
  Quote(
    text: "Quality is not an act, it is a habit.",
    author: "Aristotle",
    icon: Ionicons.diamond_outline,
  ),
  Quote(
    text: "Everything you've ever wanted is on the other side of fear.",
    author: "George Addair",
    icon: Ionicons.color_filter_outline,
  ),
  Quote(
    text: "The best way to predict the future is to invent it.",
    author: "Alan Kay",
    icon: Ionicons.telescope_outline,
  ),
  Quote(
    text: "Believe you can and you're halfway there.",
    author: "Theodore Roosevelt",
    icon: Ionicons.locate_outline,
  ),
  Quote(
    text: "Your attitude, not your aptitude, will determine your altitude.",
    author: "Zig Ziglar",
    icon: Ionicons.airplane_outline,
  ),
  Quote(
    text: "Change your thoughts and you change your world.",
    author: "Norman Vincent Peale",
    icon: Ionicons.earth_outline,
  ),

  // --- PERSISTENCE & HARD WORK ---
  Quote(
    text: "It does not matter how slowly you go as long as you do not stop.",
    author: "Confucius",
    icon: Ionicons.walk_outline,
  ),
  Quote(
    text:
        "Hardships often prepare ordinary people for an extraordinary destiny.",
    author: "C.S. Lewis",
    icon: Ionicons.shield_half_outline,
  ),
  Quote(
    text:
        "Perseverance is not a long race, it is many short races one after the other.",
    author: "Walter Elliot",
    icon: Ionicons.footsteps_outline,
  ),
  Quote(
    text:
        "The difference between who you are and who you want to be is what you do.",
    author: "Unknown",
    icon: Ionicons.flash_outline,
  ),
  Quote(
    text: "Small steps lead to big changes.",
    author: "Unknown",
    icon: Ionicons.leaf_outline,
  ),
  Quote(
    text: "Work hard in silence, let your success be your noise.",
    author: "Frank Ocean",
    icon: Ionicons.volume_mute_outline,
  ),
  Quote(
    text: "Great things are done by a series of small things brought together.",
    author: "Vincent Van Gogh",
    icon: Ionicons.extension_puzzle_outline,
  ),
  Quote(
    text: "Do something today that your future self will thank you for.",
    author: "Unknown",
    icon: Ionicons.mail_outline,
  ),
  Quote(text: "Don't stop until you're proud.", author: "Unknown", icon: Ionicons.barbell_outline),
  Quote(
    text: "Focus on being productive instead of busy.",
    author: "Tim Ferriss",
    icon: Ionicons.alarm_outline,
  ),

  // --- CREATIVITY & WISDOM ---
  Quote(
    text: "Creativity is intelligence having fun.",
    author: "Albert Einstein",
    icon: Ionicons.color_palette_outline,
  ),
  Quote(
    text:
        "Logic will get you from A to B. Imagination will take you everywhere.",
    author: "Albert Einstein",
    icon: Ionicons.planet_outline,
  ),
  Quote(
    text: "If you want to lift yourself up, lift up someone else.",
    author: "Booker T. Washington",
    icon: Ionicons.people_outline,
  ),
  Quote(
    text: "What you do speaks so loudly that I cannot hear what you say.",
    author: "Ralph Waldo Emerson",
    icon: Ionicons.megaphone_outline,
  ),
  Quote(
    text: "Wisdom is knowing what to do next, skill is knowing how to do it.",
    author: "Lord Northcliffe",
    icon: Ionicons.school_outline,
  ),
  Quote(
    text:
        "Keep your face always toward the sunshineâ€”and shadows will fall behind you.",
    author: "Walt Whitman",
    icon: Ionicons.sunny_outline,
  ),
  Quote(
    text: "Innovation distinguishes between a leader and a follower.",
    author: "Steve Jobs",
    icon: Ionicons.bulb_outline,
  ),
  Quote(
    text: "Simplicity is the ultimate sophistication.",
    author: "Leonardo da Vinci",
    icon: Ionicons.pencil_outline,
  ),

  // --- SHORT & PUNCHY ---
  Quote(
    text: "Dream big. Start small. Act now.",
    author: "Robin Sharma",
    icon: Ionicons.flash_outline,
  ),
  Quote(text: "Stay hungry. Stay foolish.", author: "Steve Jobs", icon: Ionicons.restaurant_outline),
  Quote(
    text: "Do it with passion or not at all.",
    author: "Unknown",
    icon: Ionicons.heart_outline,
  ),
  Quote(text: "Make it happen.", author: "Unknown", icon: Ionicons.sparkles_outline),
  Quote(
    text: "Less perfection, more authenticity.",
    author: "Unknown",
    icon: Ionicons.happy_outline,
  ),
  Quote(text: "Prove them wrong.", author: "Unknown", icon: Ionicons.glasses_outline),
  Quote(
    text: "Mistakes are proof that you are trying.",
    author: "Unknown",
    icon: Ionicons.create_outline,
  ),
  Quote(text: "Keep going.", author: "Unknown", icon: Ionicons.infinite_outline),
  Quote(text: "Better late than never.", author: "Livy", icon: Ionicons.time_outline),
  Quote(text: "Every day is a second chance.", author: "Unknown", icon: Ionicons.refresh_outline),

  // Adding more to reach the 100+ mark...
  Quote(
    text:
        "Discipline is choosing between what you want now and what you want most.",
    author: "Abraham Lincoln",
    icon: Ionicons.list_outline,
  ),
  Quote(
    text: "If opportunity doesn't knock, build a door.",
    author: "Milton Berle",
    icon: Ionicons.log_in_outline,
  ),
  Quote(
    text: "Great things never came from comfort zones.",
    author: "Unknown",
    icon: Ionicons.snow_outline,
  ),
  Quote(
    text: "The hard days are what make you stronger.",
    author: "Aly Raisman",
    icon: Ionicons.barbell_outline,
  ),
  Quote(
    text:
        "You don't have to be great to start, but you have to start to be great.",
    author: "Zig Ziglar",
    icon: Ionicons.play_outline,
  ),
  Quote(
    text: "The energy you give is the energy you receive.",
    author: "Unknown",
    icon: Ionicons.battery_charging_outline,
  ),
  Quote(
    text:
        "Your mind is a powerful thing. When you fill it with positive thoughts, your life will start to change.",
    author: "Unknown",
    icon: Ionicons.flower_outline,
  ),
  Quote(
    text: "Be so good they can't ignore you.",
    author: "Steve Martin",
    icon: Ionicons.star_outline,
  ),
  Quote(
    text: "Grow through what you go through.",
    author: "Unknown",
    icon: Ionicons.leaf_outline,
  ),
  Quote(
    text: "Start where you are. Use what you have. Do what you can.",
    author: "Arthur Ashe",
    icon: Ionicons.pin_outline,
  ),
  Quote(
    text:
        "The only person you should try to be better than is the person you were yesterday.",
    author: "Unknown",
    icon: Ionicons.body_outline,
  ),
  Quote(
    text: "Hard work beats talent when talent doesn't work hard.",
    author: "Tim Notke",
    icon: Ionicons.fitness_outline,
  ),
  Quote(
    text:
        "The struggle you're in today is developing the strength you need for tomorrow.",
    author: "Robert Tew",
    icon: Ionicons.shield_checkmark_outline,
  ),
  Quote(
    text: "Don't wish for it, work for it.",
    author: "EstÃ©e Lauder",
    icon: Ionicons.construct_outline,
  ),
  Quote(
    text: "Failure is the opportunity to begin again more intelligently.",
    author: "Henry Ford",
    icon: Ionicons.bulb_outline,
  ),
  Quote(
    text: "You miss 100% of the shots you don't take.",
    author: "Wayne Gretzky",
    icon: Ionicons.basketball_outline,
  ),
  Quote(
    text: "Life is 10% what happens to you and 90% how you react to it.",
    author: "Charles R. Swindoll",
    icon: Ionicons.contrast_outline,
  ),
  Quote(
    text: "A winner is a dreamer who never gives up.",
    author: "Nelson Mandela",
    icon: Ionicons.medal_outline,
  ),
  Quote(text: "Don't settle for average.", author: "Unknown", icon: Ionicons.trending_up_outline),
  Quote(
    text: "Consistency is more important than perfection.",
    author: "Unknown",
    icon: Ionicons.repeat_outline,
  ),
  Quote(
    text: "Do what you love, love what you do.",
    author: "Unknown",
    icon: Ionicons.heart_outline,
  ),
  Quote(
    text:
        "Happiness is not something readymade. It comes from your own actions.",
    author: "Dalai Lama",
    icon: Ionicons.sunny_outline,
  ),
  Quote(
    text: "Take the risk or lose the chance.",
    author: "Unknown",
    icon: Ionicons.dice_outline,
  ),
  Quote(
    text: "Fall seven times, stand up eight.",
    author: "Japanese Proverb",
    icon: Ionicons.arrow_up_outline,
  ),
  Quote(
    text: "Turn your wounds into wisdom.",
    author: "Oprah Winfrey",
    icon: Ionicons.flame_outline,
  ),
  Quote(
    text: "Small progress is still progress.",
    author: "Unknown",
    icon: Ionicons.walk_outline,
  ),
  Quote(
    text: "The goal is not to be rich, the goal is to be free.",
    author: "Unknown",
    icon: Ionicons.airplane_outline,
  ),
  Quote(
    text: "Be the change you wish to see in the world.",
    author: "Mahatma Gandhi",
    icon: Ionicons.leaf_outline,
  ),
  Quote(
    text: "Work until your idols become your rivals.",
    author: "Unknown",
    icon: Ionicons.glasses_outline,
  ),
  Quote(text: "Stay focused and extra sparkly.", author: "Unknown", icon: Ionicons.sparkles_outline),
  Quote(
    text: "Challenges are what make life interesting.",
    author: "Joshua J. Marine",
    icon: Ionicons.extension_puzzle_outline,
  ),
  Quote(
    text: "Overcoming a challenge makes life meaningful.",
    author: "Joshua J. Marine",
    icon: Ionicons.trending_up_outline,
  ),
  Quote(text: "Life is short, make it sweet.", author: "Unknown", icon: Ionicons.heart_half_outline),
  Quote(text: "Be a voice, not an echo.", author: "Unknown", icon: Ionicons.megaphone_outline),
  Quote(
    text: "Look for the magic in every day.",
    author: "Unknown",
    icon: Ionicons.sparkles_outline,
  ),
  Quote(text: "Dream it. Wish it. Do it.", author: "Unknown", icon: Ionicons.locate_outline),
  Quote(
    text: "Success is a journey, not a destination.",
    author: "Arthur Ashe",
    icon: Ionicons.navigate_outline,
  ),
  Quote(text: "If you want it, work for it.", author: "Unknown", icon: Ionicons.hammer_outline),
  Quote(
    text: "One day or Day One. You decide.",
    author: "Unknown",
    icon: Ionicons.calendar_outline,
  ),
  Quote(
    text: "Hustle until you no longer have to introduce yourself.",
    author: "Unknown",
    icon: Ionicons.people_outline,
  ),
  Quote(
    text: "Limit your 'always' and your 'nevers'.",
    author: "Amy Poehler",
    icon: Ionicons.remove_circle_outline,
  ),
  Quote(text: "Focus on the good.", author: "Unknown", icon: Ionicons.search_outline),
  Quote(
    text: "Believe in yourself as much as I believe in you.",
    author: "Unknown",
    icon: Ionicons.heart_outline,
  ),
  Quote(
    text: "Don't let yesterday take up too much of today.",
    author: "Will Rogers",
    icon: Ionicons.sunny_outline,
  ),
  Quote(
    text: "You are capable of amazing things.",
    author: "Unknown",
    icon: Ionicons.star_outline,
  ),
  Quote(text: "The best is yet to come.", author: "Frank Sinatra", icon: Ionicons.play_forward_outline),
  Quote(text: "Live your best life.", author: "Unknown", icon: Ionicons.wine_outline),
  Quote(text: "Seek respect, not attention.", author: "Unknown", icon: Ionicons.shield_outline),
  Quote(
    text: "Kindness is free, sprinkle it everywhere.",
    author: "Unknown",
    icon: Ionicons.color_wand_outline,
  ),
  Quote(text: "Your only limit is you.", author: "Unknown", icon: Ionicons.hand_right_outline),
  Quote(text: "Make today amazing.", author: "Unknown", icon: Ionicons.sunny_outline),
  Quote(text: "Never give up on your dreams.", author: "Unknown", icon: Ionicons.moon_outline),
  Quote(text: "Keep your head up.", author: "Unknown", icon: Ionicons.chevron_up_outline),
  Quote(text: "Be brave, be bold, be you.", author: "Unknown", icon: Ionicons.flash_outline),
  Quote(
    text: "You are stronger than you think.",
    author: "Unknown",
    icon: Ionicons.battery_full_outline,
  ),
  Quote(
    text: "Stay positive, work hard, make it happen.",
    author: "Unknown",
    icon: Ionicons.checkbox_outline,
  ),
  Quote(
    text: "Learn from yesterday, live for today.",
    author: "Albert Einstein",
    icon: Ionicons.book_outline,
  ),
  Quote(text: "Enjoy the little things.", author: "Unknown", icon: Ionicons.cafe_outline),
  Quote(
    text: "Start each day with a grateful heart.",
    author: "Unknown",
    icon: Ionicons.heart_outline,
  ),
];
