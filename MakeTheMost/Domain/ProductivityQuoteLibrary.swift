import Foundation

public struct QuotePrompt: Identifiable, Codable, Equatable {
    public var id: String { "\(author)_\(text.prefix(24))" }
    public var author: String
    public var sourceOrRole: String
    public var topic: String
    public var text: String
    
    public init(author: String, sourceOrRole: String, topic: String, text: String) {
        self.author = author
        self.sourceOrRole = sourceOrRole
        self.topic = topic
        self.text = text
    }
    
    public var fullReference: String {
        sourceOrRole.isEmpty ? author : "\(author) (\(sourceOrRole))"
    }
}

/// Curated Library of Productivity, Focus, and Discipline Quotes.
/// Normalized to everyday chat-friendly punctuation (`[A-Za-z0-9 .,?]`) with contractions expanded
/// for smooth, frustration-free mobile keyboard typing.
public enum ProductivityQuoteLibrary {
    public static let quotes: [ChallengeDifficulty: [QuotePrompt]] = [
        .easy: [
            QuotePrompt(author: "James Clear", sourceOrRole: "Atomic Habits", topic: "Habits & Systems", text: "You do not rise to the level of your goals. You fall to the level of your systems."),
            QuotePrompt(author: "Marcus Aurelius", sourceOrRole: "Meditations", topic: "Essentialism", text: "Ask yourself at every moment, is this necessary?"),
            QuotePrompt(author: "Peter Drucker", sourceOrRole: "Management Pioneer", topic: "Efficiency", text: "There is nothing quite so useless as doing with great efficiency something that should not be done at all."),
            QuotePrompt(author: "Cal Newport", sourceOrRole: "Deep Work", topic: "Deep Work", text: "Clarity about what matters provides clarity about what does not."),
            QuotePrompt(author: "Seneca", sourceOrRole: "Stoic Philosopher", topic: "Time Stewardship", text: "It is not that we have a short time to live, but that we waste a lot of it."),
            QuotePrompt(author: "Benjamin Franklin", sourceOrRole: "Founding Father", topic: "Time", text: "Dost thou love life? Then do not squander time, for that is the stuff life is made of."),
            QuotePrompt(author: "Greg McKeown", sourceOrRole: "Essentialism", topic: "Focus", text: "If you do not prioritize your life, someone else will."),
            QuotePrompt(author: "Bruce Lee", sourceOrRole: "Martial Artist & Philosopher", topic: "Simplicity", text: "It is not a daily increase, but a daily decrease. Hack away at the unessential."),
            QuotePrompt(author: "Tim Ferriss", sourceOrRole: "The 4-Hour Workweek", topic: "Action", text: "Focus on being productive instead of busy."),
            QuotePrompt(author: "Jim Rohn", sourceOrRole: "Author & Speaker", topic: "Discipline", text: "Discipline is the bridge between goals and accomplishment."),
            QuotePrompt(author: "Steve Jobs", sourceOrRole: "Apple Co-founder", topic: "Focus", text: "Focusing is about saying no to a hundred other good ideas."),
            QuotePrompt(author: "Mark Twain", sourceOrRole: "Author", topic: "Action", text: "The secret of getting ahead is getting started."),
            QuotePrompt(author: "Epictetus", sourceOrRole: "Stoic Philosopher", topic: "Attention", text: "No person who is not master of himself is truly free."),
            QuotePrompt(author: "Henry David Thoreau", sourceOrRole: "Walden", topic: "Intentionality", text: "It is not enough to be busy, so are the ants. The question is, what are we busy about?"),
            QuotePrompt(author: "Stephen Covey", sourceOrRole: "7 Habits of Highly Effective People", topic: "Priorities", text: "The key is not to prioritize what is on your schedule, but to schedule your priorities."),
            QuotePrompt(author: "Jocko Willink", sourceOrRole: "Discipline Equals Freedom", topic: "Discipline", text: "Do not count on motivation, count on discipline."),
            QuotePrompt(author: "Derek Sivers", sourceOrRole: "Hell Yeah or No", topic: "Decision Making", text: "If you are not saying HELL YEAH, about something, say no."),
            QuotePrompt(author: "Robin Sharma", sourceOrRole: "The 5 AM Club", topic: "Distraction", text: "An addiction to distraction is the end of your creative production."),
            QuotePrompt(author: "Sun Tzu", sourceOrRole: "The Art of War", topic: "Strategy", text: "Opportunities multiply as they are seized."),
            QuotePrompt(author: "David Allen", sourceOrRole: "Getting Things Done", topic: "Mental Clarity", text: "Your mind is for having ideas, not holding them."),
            QuotePrompt(author: "Amelia Earhart", sourceOrRole: "Aviation Pioneer", topic: "Initiation", text: "The most difficult thing is the decision to act, the rest is merely tenacity."),
            QuotePrompt(author: "Arthur Ashe", sourceOrRole: "Tennis Champion", topic: "Execution", text: "Start where you are. Use what you have. Do what you can."),
            QuotePrompt(author: "Johann Wolfgang von Goethe", sourceOrRole: "Poet & Polymath", topic: "Prioritization", text: "Things which matter most must never be at the mercy of things which matter least."),
            QuotePrompt(author: "Gary Keller", sourceOrRole: "The ONE Thing", topic: "Singular Focus", text: "Success demands singleness of purpose. You need to be doing fewer things for more effect."),
            QuotePrompt(author: "Confucius", sourceOrRole: "Philosopher", topic: "Consistency", text: "The man who moves a mountain begins by carrying away small stones."),
            QuotePrompt(author: "Naval Ravikant", sourceOrRole: "Angel Philosopher", topic: "Judgment", text: "Hard choices, easy life. Easy choices, hard life."),
            QuotePrompt(author: "Winston Churchill", sourceOrRole: "Statesman", topic: "Persistence", text: "Continuous effort, not strength or intelligence, is the key to unlocking our potential."),
            QuotePrompt(author: "Ralph Waldo Emerson", sourceOrRole: "Essayist", topic: "Present Moment", text: "Write it on your heart that every day is the best day in the year."),
            QuotePrompt(author: "Dale Carnegie", sourceOrRole: "Author", topic: "Overcoming Fear", text: "Inaction breeds doubt and fear. Action breeds confidence and courage."),
            QuotePrompt(author: "Leonardo da Vinci", sourceOrRole: "Polymath", topic: "Urgency", text: "I have been impressed with the urgency of doing. Knowing is not enough, we must apply.")
        ],
        .medium: [
            QuotePrompt(author: "Cal Newport", sourceOrRole: "Deep Work", topic: "Deep Work", text: "To produce at your peak level you need to work for extended periods with full concentration on a single task free from distraction."),
            QuotePrompt(author: "James Clear", sourceOrRole: "Atomic Habits", topic: "Identity & Habits", text: "Every action you take is a vote for the type of person you wish to become. No single instance will transform your beliefs, but as the votes build up, so does the evidence of your new identity."),
            QuotePrompt(author: "Marcus Aurelius", sourceOrRole: "Meditations", topic: "Mindful Focus", text: "Concentrate every minute like a Roman, like a man, on doing what is in front of you with precise and genuine seriousness, tenderly, willingly, with justice. And on freeing yourself from all other distractions."),
            QuotePrompt(author: "Stephen Covey", sourceOrRole: "First Things First", topic: "Priorities", text: "Most of us spend too much time on what is urgent and not enough time on what is important. Live your life by a compass, not a clock."),
            QuotePrompt(author: "Seneca", sourceOrRole: "Letters from a Stoic", topic: "Single-Tasking", text: "To be everywhere is to be nowhere. People who spend their whole life traveling end up having plenty of places where they can find hospitality, but no real friendships."),
            QuotePrompt(author: "Epictetus", sourceOrRole: "Discourses", topic: "Guarding Attention", text: "If you are careless for a single moment, do not fancy that you can recover your grasp whenever you please, but bear in mind that because of your error today your affairs will be worse tomorrow."),
            QuotePrompt(author: "Greg McKeown", sourceOrRole: "Essentialism", topic: "Essentialism", text: "The way of the Essentialist means the pursuit of less but better. It does not mean just doing less for the sake of less. It means making the wisest possible investment of your time and energy."),
            QuotePrompt(author: "Mihaly Csikszentmihalyi", sourceOrRole: "Flow", topic: "Deep Focus", text: "Control of consciousness determines the quality of life. The best moments usually occur when the body or mind of a person is stretched to its limits in a voluntary effort to accomplish something difficult and worthwhile."),
            QuotePrompt(author: "Jocko Willink", sourceOrRole: "Extreme Ownership", topic: "Self-Discipline", text: "Discipline equals freedom. If you want freedom in your life, you need self discipline, discipline to get up early, discipline to train hard, and discipline to focus on what matters most."),
            QuotePrompt(author: "Gary Keller", sourceOrRole: "The ONE Thing", topic: "Multitasking Myth", text: "Multitasking is merely the opportunity to screw up more than one thing at a time. Doing two things at once is simply dividing your focus and delivering subpar outcomes."),
            QuotePrompt(author: "Peter Drucker", sourceOrRole: "The Effective Executive", topic: "Time Consolidation", text: "Effective executives do not start with their tasks. They start with their time. They start by finding out where their time actually goes, then manage it and consolidate their discretionary time."),
            QuotePrompt(author: "Cal Newport", sourceOrRole: "Digital Minimalism", topic: "Digital Minimalism", text: "The urge to check a smartphone during moments of boredom is a modern addiction. Cultivate the ability to sit quietly with your thoughts and resist impulsive digital gratification."),
            QuotePrompt(author: "Oliver Burkeman", sourceOrRole: "Four Thousand Weeks", topic: "Time Stewardship", text: "The problem with trying to make time for everything that feels important is that you never stop to ask whether you are making time for the things that truly matter to you."),
            QuotePrompt(author: "Viktor E. Frankl", sourceOrRole: "Man's Search for Meaning", topic: "Response & Purpose", text: "Between stimulus and response there is a space. In that space is our power to choose our response. In our response lies our growth and our freedom."),
            QuotePrompt(author: "Seth Godin", sourceOrRole: "The Dip", topic: "Strategic Persistence", text: "Extraordinary benefits accrue to the tiny minority who maintain aggressive focus when everyone else gets distracted, bored, or gives up in the dip."),
            QuotePrompt(author: "Charles Duhigg", sourceOrRole: "The Power of Habit", topic: "Habit Loops", text: "Change might not be fast and it is not always easy. But with time and effort, almost any habit can be reshaped when you understand its cues, routines, and rewards."),
            QuotePrompt(author: "Annie Dillard", sourceOrRole: "The Writing Life", topic: "Daily Routine", text: "How we spend our days is, of course, how we spend our lives. What we do with this hour, and that one, is what we are doing."),
            QuotePrompt(author: "Robert Greene", sourceOrRole: "Mastery", topic: "Patience & Mastery", text: "The future belongs to those who learn more skills and combine them in creative ways. Value learning over immediate comfort and avoid the trap of premature gratification."),
            QuotePrompt(author: "Ray Dalio", sourceOrRole: "Principles", topic: "Pain & Progress", text: "Pain plus reflection equals progress. Look at the painful impulses that derail your focus, reflect honestly on their root causes, and build rules that protect your future."),
            QuotePrompt(author: "David Allen", sourceOrRole: "Getting Things Done", topic: "Clarity & Execution", text: "You can do anything, but not everything. Gain control of your commitments by defining the very next physical action required to move your project forward."),
            QuotePrompt(author: "Shane Parrish", sourceOrRole: "Clear Thinking", topic: "Second-Order Thinking", text: "Ordinary moments determine extraordinary outcomes. Master the small daily decisions when you are tired or tempted, and your long term success will take care of itself."),
            QuotePrompt(author: "Nir Eyal", sourceOrRole: "Indistractable", topic: "Internal Triggers", text: "Being indistractable means striving to do what you say you will do. Distraction is not about the technology, it is about an unwillingness to deal with underlying emotional discomfort."),
            QuotePrompt(author: "Henry Ford", sourceOrRole: "Industrialist", topic: "Preparation", text: "Before everything else, getting ready is the secret of success. Chop your own wood and it will warm you twice."),
            QuotePrompt(author: "Napoleon Hill", sourceOrRole: "Think and Grow Rich", topic: "Definiteness of Purpose", text: "Definiteness of purpose is the starting point of all achievement. Weak desires bring weak results, just as a small amount of fire makes a small amount of heat."),
            QuotePrompt(author: "George Washington", sourceOrRole: "First U.S. President", topic: "Perseverance", text: "Perseverance and spirit have done wonders in all ages. Associate with men of good quality if you esteem your own reputation, for it is better to be alone than in bad company.")
        ],
        .brutal: [
            QuotePrompt(author: "Cal Newport", sourceOrRole: "Deep Work: Rules for Focused Success", topic: "Deep Work Mastery", text: "The Deep Work Hypothesis. The ability to perform deep work is becoming increasingly rare at exactly the same time it is becoming increasingly valuable in our economy. As a consequence, the few who cultivate this skill, and then make it the core of their working life, will thrive. A life lived focused is a life filled with meaning and craftsmanship."),
            QuotePrompt(author: "James Clear", sourceOrRole: "Atomic Habits", topic: "Compound Focus", text: "Habits are the compound interest of self improvement. Getting 1 percent better every day counts for a lot in the long run. If you can get 1 percent better each day for one year, you will end up thirty seven times better by the time you are done. Conversely, if you get 1 percent worse each day for one year, you will decline nearly down to zero."),
            QuotePrompt(author: "Marcus Aurelius", sourceOrRole: "Meditations, Book 5", topic: "Morning Discipline", text: "At dawn, when you have trouble getting out of bed, tell yourself, I have to go to work as a human being. What do I have to complain of, if I am going to do what I was born for, the things which I was brought into the world to do? Or was I made for this, to huddle under the blankets and stay warm? Man was born to be active and to accomplish great deeds."),
            QuotePrompt(author: "Steven Pressfield", sourceOrRole: "The War of Art", topic: "Overcoming Resistance", text: "Resistance is experienced as fear, the degree of fear equates to the strength of Resistance. Therefore the more fear we feel about specific work or callings, the more certain we can be that we have to do it. The professional tackles the project that scares him most because he knows that greatness lies on the other side of deliberate resistance."),
            QuotePrompt(author: "Mihaly Csikszentmihalyi", sourceOrRole: "Flow: The Psychology of Optimal Experience", topic: "Psychic Energy & Attention", text: "Attention is our most scarce resource. When we allow interruptions to splinter our concentration, we scatter psychic energy that could have built mastery. Optimal experience depends on our ability to control what happens in our consciousness moment by moment, directing all mental power toward a single challenging goal until time disappears."),
            QuotePrompt(author: "Seneca", sourceOrRole: "On the Shortness of Life", topic: "Protecting Time", text: "Men are thrifty with their property, but as soon as it comes to squandering time, they are most wasteful of the one thing in which it is right to be stingy. No person hands out his money to passerby, but to how many do each of us hand out our lives. Guard your hours as your most sacred inheritance, for once wasted, no wealth on earth can purchase them back."),
            QuotePrompt(author: "Greg McKeown", sourceOrRole: "Essentialism: The Disciplined Pursuit of Less", topic: "The Disciplined Pursuit of Less", text: "Remember that if you do not prioritize your time, somebody else will take it. Only when you give yourself permission to stop trying to do it all, to stop saying yes to everyone, can you make your highest possible contribution toward the things that really matter. Protect your ability to prioritize with relentless conviction."),
            QuotePrompt(author: "Epictetus", sourceOrRole: "Enchiridion & Discourses", topic: "The Demands of Greatness", text: "How long are you going to wait before you demand the best for yourself, and in no instance bypass the discriminations of reason? You have been given the principles that you ought to endorse, and you have endorsed them. What kind of teacher, then, are you still waiting for in order to refer your self improvement to him? You are no longer a boy, but a full grown man."),
            QuotePrompt(author: "Jocko Willink & Leif Babin", sourceOrRole: "Extreme Ownership", topic: "Extreme Ownership of Habits", text: "There are no bad teams, only bad leaders. When you apply this to your own life, you realize there is no external excuse for your lack of focus or abandoned routines. You must take complete ownership of your distractions, eliminate the comfort traps in your environment, and execute the mission without hesitation or self pity."),
            QuotePrompt(author: "Viktor E. Frankl", sourceOrRole: "The Will to Meaning", topic: "Meaning and Responsibility", text: "Ultimately, man should not ask what the meaning of his life is, but rather he must recognize that it is he who is asked. In a word, each man is questioned by life, and he can only answer to life by answering for his own life, to life he can only respond by being responsible. Live as if you were living already for the second time and as if you had acted the first time as wrongly as you are about to act now."),
            QuotePrompt(author: "Theodore Roosevelt", sourceOrRole: "Citizenship in a Republic (Man in the Arena)", topic: "The Arena of Action", text: "It is not the critic who counts, not the man who points out how the strong man stumbles, or where the doer of deeds could have done them better. The credit belongs to the man who is actually in the arena, whose face is marred by dust and sweat and blood, who strives valiantly, who errs, who comes short again and again, but who at the best knows in the end the triumph of high achievement."),
            QuotePrompt(author: "Cal Newport", sourceOrRole: "So Good They Can't Ignore You", topic: "Craftsman Mindset", text: "Adopt the craftsman mindset. Regardless of what you do for a living, approach your work like a true artisan. Focus relentlessly on the quality of what you produce, hone your rare and valuable skills, and stop waiting for fleeting inspiration or passion. Consistent, focused perspiration and deliberate practice are the true ingredients of world class excellence.")
        ]
    ]
    
    public static func randomQuote(
        difficulty: ChallengeDifficulty,
        excluding currentText: String? = nil
    ) -> QuotePrompt {
        let list = quotes[difficulty] ?? quotes[.easy]!
        let filtered = list.filter { $0.text != currentText }
        let pool = filtered.isEmpty ? list : filtered
        return pool.randomElement() ?? list[0]
    }
}
