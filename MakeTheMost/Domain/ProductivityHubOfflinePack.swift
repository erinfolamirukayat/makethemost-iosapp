import Foundation

/// Expanded 310-item offline Focus Hub content pack:
/// - 100 NKJV Verse of the Day devotionals (theme, Scripture, reflection, prayer focus)
/// - 150 Language Spark flashcards & mini-quizzes (30 each across Spanish, French, German, Yoruba, Italian)
/// - 60 1-Minute Book & Focus Insights (with actionable 1-minute steps)
/// Embedded as a single pre-validated UTF-8 JSON payload for instant `< 1ms` decoding and fast Swift compilation.
enum ProductivityHubOfflinePack {
    struct Payload: Decodable {
        let verses: [VerseOfTheDayDevotion]
        let languages: [String: [LanguageSparkCard]]
        let bookInsights: [BookInsightCard]
    }

    static let loaded: Payload = {
        let data = Data(rawJson.utf8)
        do {
            return try JSONDecoder().decode(Payload.self, from: data)
        } catch {
            fatalError("Failed to decode embedded ProductivityHubOfflinePack JSON: \(error)")
        }
    }()

    private static let rawJson: String = ##"""
{
  "verses": [
    {
      "themeTag": "INTENTIONAL TIME",
      "reference": "Ephesians 5:15–16 (NKJV)",
      "verseText": "“See then that you walk circumspectly, not as fools but as wise, redeeming the time, because the days are evil.”",
      "reflection": "Distraction steals life in five-minute fragments we barely notice. Redeeming the time means trading passive scrolling for presence with God and the work set before you right now.",
      "prayerFocus": "Lord, anchor my attention in what matters today and guard my mind from restless noise."
    },
    {
      "themeTag": "PEACE OVER NOISE",
      "reference": "Isaiah 26:3 (NKJV)",
      "verseText": "“You will keep him in perfect peace, whose mind is stayed on You, because he trusts in You.”",
      "reflection": "Endless feeds promise relief from boredom or stress, yet leave the mind more scattered than before. True calm returns the moment our attention rests back on God.",
      "prayerFocus": "Father, quiet every anxious impulse in me and steady my thoughts in Your peace."
    },
    {
      "themeTag": "RENEWED FOCUS",
      "reference": "Philippians 4:8 (NKJV)",
      "verseText": "“Whatever things are true, whatever things are noble, whatever things are just, whatever things are pure, whatever things are lovely, whatever things are of good report… meditate on these things.”",
      "reflection": "Whatever fills your screen shapes the tone of your spirit. Choosing one true, noble thought right now resets the trajectory of your whole hour.",
      "prayerFocus": "Help me feed my mind with what is pure, life-giving, and worthy of attention."
    },
    {
      "themeTag": "SOUND MIND",
      "reference": "2 Timothy 1:7 (NKJV)",
      "verseText": "“For God has not given us a spirit of fear, but of power and of love and of a sound mind.”",
      "reflection": "A sound, disciplined mind is already yours in Christ—not something you have to manufacture by sheer willpower. Pause, breathe, and step back into this moment with clarity.",
      "prayerFocus": "Thank You for giving me a sound, steady mind to walk in purpose today."
    },
    {
      "themeTag": "WHOLEHEARTED WORK",
      "reference": "Colossians 3:23 (NKJV)",
      "verseText": "“And whatever you do, do it heartily, as to the Lord and not to men.”",
      "reflection": "Even ordinary tasks become sacred when done with undivided focus. Give the next thirty minutes your full heart rather than divided attention.",
      "prayerFocus": "Receive my work and study in this next hour as an offering of excellence."
    },
    {
      "themeTag": "STILLNESS & TRUST",
      "reference": "Psalm 46:10 (NKJV)",
      "verseText": "“Be still, and know that I am God; I will be exalted among the nations, I will be exalted in the earth!”",
      "reflection": "Stillness feels unfamiliar when our thumbs are trained to reach for constant stimulation. Let thirty seconds of quiet remind you that you don't need a feed to feel grounded.",
      "prayerFocus": "Teach me to welcome quiet moments instead of rushing to fill them with noise."
    },
    {
      "themeTag": "GUARDING YOUR HEART",
      "reference": "Proverbs 4:23, 25 (NKJV)",
      "verseText": "“Keep your heart with all diligence, for out of it spring the issues of life… Let your eyes look straight ahead, and your eyelids look right before you.”",
      "reflection": "Where your eyes wander, your desires soon follow. Looking straight ahead at your calling today protects both your peace and your momentum.",
      "prayerFocus": "Keep my eyes fixed straight ahead on the priorities You have placed in my hands."
    },
    {
      "themeTag": "DAILY WISDOM",
      "reference": "Psalm 90:12 (NKJV)",
      "verseText": "“So teach us to number our days, that we may gain a heart of wisdom.”",
      "reflection": "Wisdom grows when we treat today's hours as a gift rather than time to burn through. This single pause just reclaimed minutes you can invest meaningfully.",
      "prayerFocus": "Grant me wisdom to invest this hour in something I will be glad I did tonight."
    },
    {
      "themeTag": "ESTABLISHED THOUGHTS",
      "reference": "Proverbs 16:3 (NKJV)",
      "verseText": "“Commit your works to the Lord, and your thoughts will be established.”",
      "reflection": "Scattered thoughts settle once we commit our next concrete step to God and begin acting on it. Clarity follows commitment.",
      "prayerFocus": "I commit my next task into Your hands—establish my focus as I begin."
    },
    {
      "themeTag": "NEW MERCIES",
      "reference": "Lamentations 3:22–23 (NKJV)",
      "verseText": "“Through the Lord’s mercies we are not consumed, because His compassions fail not. They are new every morning; great is Your faithfulness.”",
      "reflection": "No matter how distracted earlier hours felt, every pause is a clean slate to restart your focus with grace rather than guilt.",
      "prayerFocus": "Thank You for fresh mercy right now to make the most of the rest of today."
    },
    {
      "themeTag": "SELF-MASTERY",
      "reference": "Proverbs 25:28 (NKJV)",
      "verseText": "“Whoever has no rule over his own spirit is like a city broken down, without walls.”",
      "reflection": "Healthy boundaries around our phones are like walls around a city—they don't imprison us; they protect the peace and fruitfulness inside.",
      "prayerFocus": "Strengthen the walls of self-control around my time, eyes, and habits today."
    },
    {
      "themeTag": "WISE STEWARDSHIP",
      "reference": "Colossians 4:5 (NKJV)",
      "verseText": "“Walk in wisdom toward those who are outside, redeeming the time.”",
      "reflection": "People notice a calm, present life in an age of hurry and distraction. Being fully present is one of the clearest testimonies of wisdom.",
      "prayerFocus": "Help me live attentively so I am fully present with the people around me."
    },
    {
      "themeTag": "ENDURING GOOD",
      "reference": "Galatians 6:9 (NKJV)",
      "verseText": "“And let us not grow weary while doing good, for in due season we shall reap if we do not lose heart.”",
      "reflection": "Meaningful work often feels slow before it bears visible fruit, which tempts us to escape into instant digital dopamine. Stay faithful—the harvest comes in due season.",
      "prayerFocus": "Renew my energy for faithful, unseen work whose fruit is still growing."
    },
    {
      "themeTag": "CONSTANT GRATITUDE",
      "reference": "1 Thessalonians 5:16–18 (NKJV)",
      "verseText": "“Rejoice always, pray without ceasing, in everything give thanks; for this is the will of God in Christ Jesus for you.”",
      "reflection": "Social comparison breeds subtle discontentment, while gratitude restores joy in seconds. Name one gift in front of you before moving on.",
      "prayerFocus": "Turn every restless urge today into a quick breath of thanksgiving to You."
    },
    {
      "themeTag": "GUIDING LIGHT",
      "reference": "Psalm 119:105 (NKJV)",
      "verseText": "“Your word is a lamp to my feet and a light to my path.”",
      "reflection": "A lamp lights the very next step, not ten miles ahead. You don't need to solve everything at once—just take the clear step right before you.",
      "prayerFocus": "Shine clarity on my next step today and keep me walking steadily in it."
    },
    {
      "themeTag": "FRUITFUL LABOR",
      "reference": "Proverbs 14:23 (NKJV)",
      "verseText": "“In all labor there is profit, but idle chatter leads only to poverty.”",
      "reflection": "Endless online commentary consumes mental energy without building anything real. Quiet, focused effort always leaves you richer than noise.",
      "prayerFocus": "Deliver me from empty noise and bless the focused work of my hands."
    },
    {
      "themeTag": "SPIRITUAL STRENGTH",
      "reference": "James 4:7–8 (NKJV)",
      "verseText": "“Therefore submit to God. Resist the devil and he will flee from you. Draw near to God and He will draw near to you.”",
      "reflection": "Resisting an unhelpful impulse isn't just saying no to a screen—it's drawing near to a better Presence.",
      "prayerFocus": "As I step back from distraction right now, draw near and refresh my spirit."
    },
    {
      "themeTag": "WHOLEHEARTED TRUST",
      "reference": "Proverbs 3:5–6 (NKJV)",
      "verseText": "“Trust in the Lord with all your heart, and lean not on your own understanding; in all your ways acknowledge Him, and He shall direct your paths.”",
      "reflection": "Sometimes we scroll to avoid uncertainty about a decision or task. Bringing that uncertainty directly to God invites His direction.",
      "prayerFocus": "I trust You with what feels uncertain today; direct my path step by step."
    },
    {
      "themeTag": "HIGHER PERSPECTIVE",
      "reference": "Colossians 3:2 (NKJV)",
      "verseText": "“Set your mind on things above, not on things on the earth.”",
      "reflection": "Outrage cycles and trending feeds shrink our perspective down to temporary noise. Lifting your gaze restores proportion and peace.",
      "prayerFocus": "Lift my mind above passing noise and anchor me in eternal priorities."
    },
    {
      "themeTag": "DILIGENT HANDS",
      "reference": "Proverbs 13:4 (NKJV)",
      "verseText": "“The soul of a lazy man desires, and has nothing; but the soul of the diligent shall be made rich.”",
      "reflection": "Wishing for progress while giving our best hours to distraction leaves the soul hungry. Diligence turns intention into real satisfaction.",
      "prayerFocus": "Replace passive wishing in me with steady, joyful diligence today."
    },
    {
      "themeTag": "GUARDED EYES",
      "reference": "Psalm 119:37 (NKJV)",
      "verseText": "“Turn away my eyes from looking at worthless things, and revive me in Your way.”",
      "reflection": "Notice how the Psalmist links turning away from worthless sights with feeling revived. Protecting your eyes literally restores your vitality.",
      "prayerFocus": "Turn my eyes away from empty scrolling and revive my energy in Your way."
    },
    {
      "themeTag": "EVERYDAY GLORY",
      "reference": "1 Corinthians 10:31 (NKJV)",
      "verseText": "“Therefore, whether you eat or drink, or whatever you do, do all to the glory of God.”",
      "reflection": "How you spend an ordinary Tuesday afternoon can honor God just as much as Sunday morning when lived with intention.",
      "prayerFocus": "Let how I steward this ordinary hour bring quiet honor to You."
    },
    {
      "themeTag": "FIRST THINGS FIRST",
      "reference": "Matthew 6:33 (NKJV)",
      "verseText": "“But seek first the kingdom of God and His righteousness, and all these things shall be added to you.”",
      "reflection": "When first things stay first, lesser things fall naturally into order instead of competing for control of your day.",
      "prayerFocus": "Keep Your kingdom and character at the center of my choices today."
    },
    {
      "themeTag": "CHRIST'S STRENGTH",
      "reference": "Philippians 4:13 (NKJV)",
      "verseText": "“I can do all things through Christ who strengthens me.”",
      "reflection": "When a difficult assignment or responsibility makes you want to procrastinate, remember you don't tackle hard things in your own strength alone.",
      "prayerFocus": "Strengthen me through Christ to tackle the challenging work in front of me."
    },
    {
      "themeTag": "STEADY PROGRESS",
      "reference": "Proverbs 21:5 (NKJV)",
      "verseText": "“The plans of the diligent lead surely to plenty, but those of everyone who is hasty, surely to poverty.”",
      "reflection": "Hurry and distraction go hand in hand. Slowing down to work a clear plan steadily produces lasting results.",
      "prayerFocus": "Slow down my haste and help me work through today's plan with calm focus."
    },
    {
      "themeTag": "COMMITTED WAY",
      "reference": "Psalm 37:5 (NKJV)",
      "verseText": "“Commit your way to the Lord, trust also in Him, and He shall bring it to pass.”",
      "reflection": "You are responsible for faithful effort today; God carries the weight of the long-term outcome.",
      "prayerFocus": "I place my effort in Your hands and release anxiety over the outcome."
    },
    {
      "themeTag": "PATIENT HOPE",
      "reference": "Romans 12:12 (NKJV)",
      "verseText": "“Rejoicing in hope, patient in tribulation, continuing steadfastly in prayer.”",
      "reflection": "When pressure rises, turn the urge to numb out on your phone into a ten-second prayer of hope and endurance.",
      "prayerFocus": "Keep me hopeful under pressure and quick to turn stress into prayer."
    },
    {
      "themeTag": "CASTING ANXIETY",
      "reference": "1 Peter 5:7 (NKJV)",
      "verseText": "“Casting all your care upon Him, for He cares for you.”",
      "reflection": "Many distraction habits begin as unspoken worry. Hand that heavy thought directly to the One who genuinely cares for you.",
      "prayerFocus": "I hand over the worry sitting in the back of my mind to Your care."
    },
    {
      "themeTag": "LISTENING HEART",
      "reference": "James 1:19 (NKJV)",
      "verseText": "“So then, my beloved brethren, let every man be swift to hear, slow to speak, slow to wrath.”",
      "reflection": "Digital feeds train us to react instantly to everything. Practicing slowness and attentive listening sets you apart in wisdom.",
      "prayerFocus": "Make me unhurried, attentive to listen, and slow to react today."
    },
    {
      "themeTag": "TREASURED WORD",
      "reference": "Psalm 119:11 (NKJV)",
      "verseText": "“Your word I have hidden in my heart, that I might not sin against You.”",
      "reflection": "Carrying one verse in your memory throughout the afternoon anchors your mind far better than a hundred fleeting notifications.",
      "prayerFocus": "Plant Your truth deeply in my heart so it guides my choices automatically."
    },
    {
      "themeTag": "LAYING ASIDE WEIGHTS",
      "reference": "Hebrews 12:1 (NKJV)",
      "verseText": "“Let us lay aside every weight, and the sin which so easily ensnares us, and let us run with endurance the race that is set before us.”",
      "reflection": "Not every distraction is evil—some are simply heavy weights that slow down the race you were meant to run.",
      "prayerFocus": "Show me any unnecessary digital weight I can set down to run lighter today."
    },
    {
      "themeTag": "WHOLEHEARTED EFFORT",
      "reference": "Ecclesiastes 9:10 (NKJV)",
      "verseText": "“Whatever your hand finds to do, do it with your might…”",
      "reflection": "Half-hearted work stretched across three open apps takes twice as long and drains twice the joy. Give one task your full might.",
      "prayerFocus": "Help me pour full, undivided energy into the task right in front of me."
    },
    {
      "themeTag": "RENEWED MIND",
      "reference": "Romans 12:2 (NKJV)",
      "verseText": "“And do not be conformed to this world, but be transformed by the renewing of your mind, that you may prove what is that good and acceptable and perfect will of God.”",
      "reflection": "Algorithms are designed to conform your attention to crowd impulses. Every intentional pause renews your mind toward God's purpose.",
      "prayerFocus": "Renew my thinking patterns so I live by purpose rather than impulse."
    },
    {
      "themeTag": "WAY OF ESCAPE",
      "reference": "1 Corinthians 10:13 (NKJV)",
      "verseText": "“God is faithful, who will not allow you to be tempted beyond what you are able, but with the temptation will also make the way of escape…”",
      "reflection": "This very pause is a way of escape—a five-second doorway out of automatic habit and back into freedom.",
      "prayerFocus": "Thank You for always providing a clear doorway back to self-control."
    },
    {
      "themeTag": "RUNNING TO WIN",
      "reference": "1 Corinthians 9:24–25 (NKJV)",
      "verseText": "“Run in such a way that you may obtain it. And everyone who competes for the prize is temperate in all things.”",
      "reflection": "Athletes gladly say no to good things so they can say yes to excellence. Intentional boundaries train your attention for high callings.",
      "prayerFocus": "Train me in joyful self-discipline for the calling You have set ahead of me."
    },
    {
      "themeTag": "CAPTIVE THOUGHTS",
      "reference": "2 Corinthians 10:5 (NKJV)",
      "verseText": "“…bringing every thought into captivity to the obedience of Christ.”",
      "reflection": "You don't have to follow every wandering impulse that knocks on your attention. Catch the thought early and redirect it purposefully.",
      "prayerFocus": "Help me catch wandering impulses early and align my mind with Christ."
    },
    {
      "themeTag": "FRUIT OF THE SPIRIT",
      "reference": "Galatians 5:22–23 (NKJV)",
      "verseText": "“But the fruit of the Spirit is love, joy, peace, longsuffering, kindness, goodness, faithfulness, gentleness, self-control.”",
      "reflection": "Self-control is not grim austerity—it grows right alongside love, joy, and peace as fruit of walking with God's Spirit.",
      "prayerFocus": "Grow Your Spirit's fruit of peace, patience, and self-control in me today."
    },
    {
      "themeTag": "PATIENT MATURITY",
      "reference": "James 1:4 (NKJV)",
      "verseText": "“But let patience have its perfect work, that you may be perfect and complete, lacking nothing.”",
      "reflection": "Sitting through a difficult problem without escaping to another app builds deep mental endurance that shortcuts never produce.",
      "prayerFocus": "Build patient endurance in me when tasks feel slow or demanding."
    },
    {
      "themeTag": "ALERT MIND",
      "reference": "1 Peter 1:13 (NKJV)",
      "verseText": "“Therefore gird up the loins of your mind, be sober, and rest your hope fully upon the grace that is to be brought to you…”",
      "reflection": "An alert, gathered mind notices beauty, opportunity, and people that a numbed, distracted mind walks right past.",
      "prayerFocus": "Keep my mind clear, awake, and anchored in confident hope today."
    },
    {
      "themeTag": "RENEWED STRENGTH",
      "reference": "Isaiah 40:31 (NKJV)",
      "verseText": "“But those who wait on the Lord shall renew their strength; they shall mount up with wings like eagles, they shall run and not be weary, they shall walk and not faint.”",
      "reflection": "Screens simulate rest while tiring your eyes and mind; waiting quietly on God genuinely replenishes depleted strength.",
      "prayerFocus": "As I pause before You now, refresh my tired mind and renew my strength."
    },
    {
      "themeTag": "DEEP ROOTS",
      "reference": "Psalm 1:2–3 (NKJV)",
      "verseText": "“But his delight is in the law of the Lord, and in His law he meditates day and night. He shall be like a tree planted by the rivers of water…”",
      "reflection": "Deep roots grow from steady daily nourishment, not occasional bursts. Even two minutes in Scripture waters your soul mid-day.",
      "prayerFocus": "Root my life deeply by Your streams so I bear steady fruit in every season."
    },
    {
      "themeTag": "COURAGEOUS MEDITATION",
      "reference": "Joshua 1:8–9 (NKJV)",
      "verseText": "“Be strong and of good courage; do not be afraid, nor be dismayed, for the Lord your God is with you wherever you go.”",
      "reflection": "Procrastination often masks a quiet fear of falling short. Step into your work with courage—God goes right into it with you.",
      "prayerFocus": "Replace hesitation with courage as I step back into my responsibilities."
    },
    {
      "themeTag": "UNENTANGLED FOCUS",
      "reference": "2 Timothy 2:4 (NKJV)",
      "verseText": "“No one engaged in warfare entangles himself with the affairs of this life, that he may please him who enlisted him as a soldier.”",
      "reflection": "Staying unentangled from trivial online drama frees enormous mental bandwidth for your real mission and loved ones.",
      "prayerFocus": "Keep me unentangled from trivial distractions and faithful to my mission."
    },
    {
      "themeTag": "DELIGHT IN THE LORD",
      "reference": "Psalm 37:4 (NKJV)",
      "verseText": "“Delight yourself also in the Lord, and He shall give you the desires of your heart.”",
      "reflection": "When God is our deepest delight, lesser cravings lose their grip and healthier desires take shape naturally within us.",
      "prayerFocus": "Reshape my desires as I find my truest satisfaction in You."
    },
    {
      "themeTag": "QUIET STRENGTH",
      "reference": "Proverbs 16:32 (NKJV)",
      "verseText": "“He who is slow to anger is better than the mighty, and he who rules his spirit than he who takes a city.”",
      "reflection": "Mastering a small impulse in private when nobody is watching is genuine greatness in God's eyes.",
      "prayerFocus": "Help me rule my impulses quietly and faithfully in unseen moments today."
    },
    {
      "themeTag": "LIFE AND PEACE",
      "reference": "Romans 8:6 (NKJV)",
      "verseText": "“For to be carnally minded is death, but to be spiritually minded is life and peace.”",
      "reflection": "Ask after any habit: does this leave me with more life and peace, or less? Follow the path that multiplies life and peace.",
      "prayerFocus": "Guide my mind toward thoughts and habits that produce life and peace."
    },
    {
      "themeTag": "SHINING IN CLARITY",
      "reference": "Philippians 2:14–15 (NKJV)",
      "verseText": "“Do all things without complaining and disputing, that you may become… children of God without fault… among whom you shine as lights in the world.”",
      "reflection": "Cheerful, focused diligence without complaining stands out like a bright lamp in a cynical, distracted culture.",
      "prayerFocus": "Fill my work attitude with gratitude and light free of complaint today."
    },
    {
      "themeTag": "ESTABLISH OUR HANDS",
      "reference": "Psalm 90:17 (NKJV)",
      "verseText": "“And let the beauty of the Lord our God be upon us, and establish the work of our hands for us; yes, establish the work of our hands.”",
      "reflection": "Ask God not merely to help you finish tasks, but to make the work of your hands enduring, useful, and beautiful.",
      "prayerFocus": "Rest Your favor upon me and establish the lasting work of my hands today."
    },
    {
      "themeTag": "ARMOR OF TRUTH",
      "reference": "Ephesians 6:10–11 (NKJV)",
      "verseText": "“Finally, my brethren, be strong in the Lord and in the power of His might. Put on the whole armor of God…”",
      "reflection": "Daily discipline isn't fought with willpower alone; standing dressed in truth, peace, and faith keeps you steady all day long.",
      "prayerFocus": "Clothe me in Your strength, truth, and peace for every challenge ahead."
    },
    {
      "themeTag": "ONE THING FOCUS",
      "reference": "Philippians 3:13–14 (NKJV)",
      "verseText": "“…one thing I do, forgetting those things which are behind and reaching forward to those things which are ahead, I press toward the goal…”",
      "reflection": "Notice Paul's phrase: 'one thing I do.' Let go of yesterday's stumbles and lean forward into the single priority right ahead.",
      "prayerFocus": "Release me from yesterday's regrets and focus me on pressing forward today."
    },
    {
      "themeTag": "CLEAR VISION",
      "reference": "Matthew 6:21–22 (NKJV)",
      "verseText": "“For where your treasure is, there your heart will be also. The lamp of the body is the eye. If therefore your eye is good, your whole body will be full of light.”",
      "reflection": "What we repeatedly gaze at trains our heart on what to treasure. Clear, intentional vision fills your whole inner life with light.",
      "prayerFocus": "Keep my eyes clear and single-minded so my heart treasures what is good."
    },
    {
      "themeTag": "THRONE OF GRACE",
      "reference": "Hebrews 4:16 (NKJV)",
      "verseText": "“Let us therefore come boldly to the throne of grace, that we may obtain mercy and find grace to help in time of need.”",
      "reflection": "Whenever you hit mental fatigue or overwhelm, come straight to God's throne of grace for timely help instead of numbing out.",
      "prayerFocus": "I come boldly for fresh grace and mental clarity in this exact moment."
    },
    {
      "themeTag": "GREAT REWARD",
      "reference": "Psalm 19:7, 11 (NKJV)",
      "verseText": "“The law of the Lord is perfect, converting the soul… Moreover by them Your servant is warned, and in keeping them there is great reward.”",
      "reflection": "God's boundaries never exist to rob you of joy—in keeping them there is deep, lasting reward.",
      "prayerFocus": "Refresh my soul through Your Word and help me walk in its rich reward."
    },
    {
      "themeTag": "REMEMBERING BENEFITS",
      "reference": "Psalm 103:1–2 (NKJV)",
      "verseText": "“Bless the Lord, O my soul; and all that is within me, bless His holy name! Bless the Lord, O my soul, and forget not all His benefits.”",
      "reflection": "Pausing for ten seconds to recall God's kindnesses instantly lifts heaviness and restores perspective.",
      "prayerFocus": "Wake up gratitude within my soul so I never forget Your daily goodness."
    },
    {
      "themeTag": "HIGHER THOUGHTS",
      "reference": "Isaiah 55:8–9 (NKJV)",
      "verseText": "“For as the heavens are higher than the earth, so are My ways higher than your ways, and My thoughts than your thoughts.”",
      "reflection": "You don't have to scroll for answers to everything right now. Rest securely in God's wiser, higher perspective over your life.",
      "prayerFocus": "Help me rest in Your higher wisdom even where I cannot see the full picture."
    },
    {
      "themeTag": "RULING PEACE",
      "reference": "Colossians 3:15–16 (NKJV)",
      "verseText": "“And let the peace of God rule in your hearts… Let the word of Christ dwell in you richly in all wisdom…”",
      "reflection": "Let peace act as the umpire of your habits: when an app agitates or scatters your peace, step away and let Christ's Word dwell richly.",
      "prayerFocus": "Let Your peace umpire my choices and guard the quietness of my heart."
    },
    {
      "themeTag": "EQUIPPED FOR GOOD",
      "reference": "2 Timothy 3:16–17 (NKJV)",
      "verseText": "“All Scripture is given by inspiration of God… that the man of God may be complete, thoroughly equipped for every good work.”",
      "reflection": "Every brief moment spent anchored in Scripture equips you practically for the real work and relationships waiting today.",
      "prayerFocus": "Equip me thoroughly for every good work You have prepared for me today."
    },
    {
      "themeTag": "FEARLESS CONFIDENCE",
      "reference": "Psalm 27:1, 4 (NKJV)",
      "verseText": "“The Lord is my light and my salvation; whom shall I fear? The Lord is the strength of my life; of whom shall I be afraid?”",
      "reflection": "With God as your light and strength, you can face hard conversations, deadlines, and decisions calmly rather than avoiding them.",
      "prayerFocus": "Be my light and strength as I face today's responsibilities without fear."
    },
    {
      "themeTag": "PURSUING PEACE",
      "reference": "Psalm 34:14 (NKJV)",
      "verseText": "“Depart from evil and do good; seek peace and pursue it.”",
      "reflection": "Peace rarely happens by accident in a noisy digital world—we have to actively seek it and pursue it through intentional habits.",
      "prayerFocus": "Show me practical ways to pursue peace and do good in this next hour."
    },
    {
      "themeTag": "HIDDEN TREASURE",
      "reference": "Proverbs 2:4–6 (NKJV)",
      "verseText": "“If you seek her as silver, and search for her as for hidden treasures… For the Lord gives wisdom; from His mouth come knowledge and understanding.”",
      "reflection": "Surface scrolling skims shallow headlines; patient focus uncovers deep wisdom and understanding like hidden silver.",
      "prayerFocus": "Give me hunger for deep wisdom and understanding in my study and work."
    },
    {
      "themeTag": "CITY ON A HILL",
      "reference": "Matthew 5:14, 16 (NKJV)",
      "verseText": "“You are the light of the world… Let your light so shine before men, that they may see your good works and glorify your Father in heaven.”",
      "reflection": "Your gifts make zero impact while hidden behind endless consumption. Step out and build, serve, and shine today.",
      "prayerFocus": "Move me from passive consumption into purposeful creation and service today."
    },
    {
      "themeTag": "FERVENT IN SPIRIT",
      "reference": "Romans 12:11 (NKJV)",
      "verseText": "“…not lagging in diligence, fervent in spirit, serving the Lord…”",
      "reflection": "Diligence doesn't mean cold perfectionism—it means warm, spirited devotion poured into serving God through your daily craft.",
      "prayerFocus": "Keep my spirit warm, engaged, and diligent in everything I put my hand to."
    },
    {
      "themeTag": "OVERCOMING WITH GOOD",
      "reference": "Romans 12:21 (NKJV)",
      "verseText": "“Do not be overcome by evil, but overcome evil with good.”",
      "reflection": "You break a bad habit fastest not merely by fighting it, but by crowding it out with a genuinely life-giving habit.",
      "prayerFocus": "Help me crowd out every draining habit with purposeful, life-giving good."
    },
    {
      "themeTag": "WALKING IN THE SPIRIT",
      "reference": "Galatians 5:16 (NKJV)",
      "verseText": "“I say then: Walk in the Spirit, and you shall not fulfill the lust of the flesh.”",
      "reflection": "Walking is a rhythm of small, steady steps. Walk with God through this next ten-minute block, and impulsive cravings lose power.",
      "prayerFocus": "Walk with me step by step through this hour by Your Spirit."
    },
    {
      "themeTag": "EDIFYING WORDS",
      "reference": "Ephesians 4:29 (NKJV)",
      "verseText": "“Let no corrupt word proceed out of your mouth, but what is good for necessary edification, that it may impart grace to the hearers.”",
      "reflection": "Before typing or speaking today, ask: will this build someone up and impart grace? Intentional words transform atmospheres.",
      "prayerFocus": "Make every message I send and word I speak today build others up in grace."
    },
    {
      "themeTag": "GUARDED PEACE",
      "reference": "Philippians 4:6–7 (NKJV)",
      "verseText": "“Be anxious for nothing, but in everything by prayer and supplication, with thanksgiving, let your requests be made known to God; and the peace of God… will guard your hearts and minds…”",
      "reflection": "Prayer plus thanksgiving posts a sentry at the door of your heart and mind, guarding your focus better than any distraction ever could.",
      "prayerFocus": "Guard my heart and mind in Christ's peace as I bring today's cares to You."
    },
    {
      "themeTag": "MORNING DIRECTION",
      "reference": "Psalm 5:3 (NKJV)",
      "verseText": "“My voice You shall hear in the morning, O Lord; in the morning I will direct it to You, and I will look up.”",
      "reflection": "Looking up to God before looking down at glowing feeds sets an unshakeable compass for the rest of your day.",
      "prayerFocus": "Fix my eyes upward on You first so my whole day stays aligned."
    },
    {
      "themeTag": "JOYFUL PRESENCE",
      "reference": "Psalm 16:8, 11 (NKJV)",
      "verseText": "“I have set the Lord always before me; because He is at my right hand I shall not be moved… In Your presence is fullness of joy.”",
      "reflection": "Entertainment offers brief amusement; God's presence offers fullness of joy that leaves no regret behind.",
      "prayerFocus": "Keep me aware of Your nearness right beside me in this very moment."
    },
    {
      "themeTag": "RESTORED SOUL",
      "reference": "Psalm 23:1–3 (NKJV)",
      "verseText": "“The Lord is my shepherd; I shall not want… He leads me beside the still waters. He restores my soul.”",
      "reflection": "Noisy feeds churn like rapids; your Shepherd leads you beside still waters to genuinely restore your soul.",
      "prayerFocus": "Lead my hurried mind beside Your still waters and restore my soul."
    },
    {
      "themeTag": "COURAGEOUS WAITING",
      "reference": "Psalm 27:14 (NKJV)",
      "verseText": "“Wait on the Lord; be of good courage, and He shall strengthen your heart; wait, I say, on the Lord!”",
      "reflection": "Waiting without reaching for instant distraction takes quiet courage—and right inside that pause, God strengthens your heart.",
      "prayerFocus": "Give me calm courage to wait quietly on You without reaching for noise."
    },
    {
      "themeTag": "LOVING GUIDANCE",
      "reference": "Psalm 32:8 (NKJV)",
      "verseText": "“I will instruct you and teach you in the way you should go; I will guide you with My eye.”",
      "reflection": "Someone guided by a friend's eye stays attentive and close. Stay close enough in quietness to catch God's gentle promptings today.",
      "prayerFocus": "Keep me attentive to Your gentle wisdom in every decision I make today."
    },
    {
      "themeTag": "CLEAN HEART",
      "reference": "Psalm 51:10 (NKJV)",
      "verseText": "“Create in me a clean heart, O God, and renew a steadfast spirit within me.”",
      "reflection": "Whenever your resolve feels worn thin, ask God directly for a renewed, steadfast spirit—that is a prayer He loves to answer.",
      "prayerFocus": "Create a clean, uncluttered heart in me and renew a steadfast spirit."
    },
    {
      "themeTag": "ROCK HIGHER THAN I",
      "reference": "Psalm 61:2 (NKJV)",
      "verseText": "“When my heart is overwhelmed, lead me to the rock that is higher than I.”",
      "reflection": "Overwhelm tempts us to hide in endless scrolling, which only delays the pile of tasks. Step up onto the Rock for calm vantage and strength.",
      "prayerFocus": "When tasks feel overwhelming, lift me onto Your steady Rock of clarity."
    },
    {
      "themeTag": "SOUL REST",
      "reference": "Psalm 62:5–6 (NKJV)",
      "verseText": "“My soul, wait silently for God alone, for my expectation is from Him. He only is my rock and my salvation; He is my defense; I shall not be moved.”",
      "reflection": "Speak gently to your own restless mind the way David did: 'Wait silently for God alone.' Quiet expectation steadies everything.",
      "prayerFocus": "Anchor my expectation in You alone so nothing shakes my focus today."
    },
    {
      "themeTag": "BETTER ONE DAY",
      "reference": "Psalm 84:10–11 (NKJV)",
      "verseText": "“For the Lord God is a sun and shield; the Lord will give grace and glory; no good thing will He withhold from those who walk uprightly.”",
      "reflection": "Fear of missing out fades when you trust this promise: God withholds no truly good thing from those who walk uprightly.",
      "prayerFocus": "Free me from fear of missing out; I trust You hold every good thing for me."
    },
    {
      "themeTag": "UNAFRAID FOCUS",
      "reference": "Psalm 112:7 (NKJV)",
      "verseText": "“He will not be afraid of evil tidings; his heart is steadfast, trusting in the Lord.”",
      "reflection": "Doom-scrolling thrives on anxious headline-checking. A heart steadfastly trusting God doesn't need constant news monitoring to stay at peace.",
      "prayerFocus": "Steady my heart in trust so anxious headlines never hijack my peace."
    },
    {
      "themeTag": "THIS IS THE DAY",
      "reference": "Psalm 118:24 (NKJV)",
      "verseText": "“This is the day the Lord has made; we will rejoice and be glad in it.”",
      "reflection": "Today is not an obstacle to survive on autopilot—it is a unique day crafted by God to live awake and glad.",
      "prayerFocus": "Open my eyes to rejoice and live fully awake in the day You have made."
    },
    {
      "themeTag": "MAKER OF HEAVEN",
      "reference": "Psalm 121:1–2 (NKJV)",
      "verseText": "“I will lift up my eyes to the hills—from whence comes my help? My help comes from the Lord, who made heaven and earth.”",
      "reflection": "When you hit a wall in your work or studies, lift your eyes higher than your screen—your Helper made heaven and earth.",
      "prayerFocus": "Maker of heaven and earth, be my present help in today's challenges."
    },
    {
      "themeTag": "RESTFUL WORK",
      "reference": "Psalm 127:1–2 (NKJV)",
      "verseText": "“Unless the Lord builds the house, they labor in vain who build it… For so He gives His beloved sleep.”",
      "reflection": "Partnering with God lets you work diligently during work hours and rest deeply at night without late-night scrolling.",
      "prayerFocus": "Build today's work with me so I can labor fruitfully and rest peacefully."
    },
    {
      "themeTag": "SEARCH ME",
      "reference": "Psalm 139:23–24 (NKJV)",
      "verseText": "“Search me, O God, and know my heart; try me, and know my anxieties; and see if there is any wicked way in me, and lead me in the way everlasting.”",
      "reflection": "Unexamined restlessness drives impulsive phone pickups. Letting God gently surface what's beneath the restlessness brings real healing.",
      "prayerFocus": "Search my heart gently, calm my hidden anxieties, and lead me forward."
    },
    {
      "themeTag": "MORNING LOVINGKINDNESS",
      "reference": "Psalm 143:8 (NKJV)",
      "verseText": "“Cause me to hear Your lovingkindness in the morning, for in You do I trust; cause me to know the way in which I should walk, for I lift up my soul to You.”",
      "reflection": "Every time you lift your attention back to God, He faithfully shows you the wise path for the very next hour.",
      "prayerFocus": "Remind me of Your lovingkindness and show me the wise path for this hour."
    },
    {
      "themeTag": "PRUDENT STEPS",
      "reference": "Proverbs 14:15 (NKJV)",
      "verseText": "“The simple believes every word, but the prudent considers well his steps.”",
      "reflection": "Intentional people pause to ask where a habit leads before tapping. Considering your steps is the hallmark of prudence.",
      "prayerFocus": "Make me thoughtful and deliberate about where each small choice leads."
    },
    {
      "themeTag": "REFRESHING OTHERS",
      "reference": "Proverbs 11:25 (NKJV)",
      "verseText": "“The generous soul will be made rich, and he who waters will also be watered himself.”",
      "reflection": "Sending one thoughtful encouragement to a real friend refreshes you ten times more than scrolling past a hundred strangers.",
      "prayerFocus": "Show me one person I can genuinely encourage or serve today."
    },
    {
      "themeTag": "WISE COMPANIONS",
      "reference": "Proverbs 13:20 (NKJV)",
      "verseText": "“He who walks with wise men will be wise, but the companion of fools will be destroyed.”",
      "reflection": "The voices we listen to daily on our screens are our digital companions. Choose voices that sharpen your character and wisdom.",
      "prayerFocus": "Surround my mind with wise mentors, books, and companions."
    },
    {
      "themeTag": "GENTLE ANSWER",
      "reference": "Proverbs 15:1 (NKJV)",
      "verseText": "“A soft answer turns away wrath, but a harsh word stirs up anger.”",
      "reflection": "Stepping away from heated online threads preserves gentleness for the people who actually share your home and work.",
      "prayerFocus": "Clothe my speech in calm gentleness that brings peace wherever I go."
    },
    {
      "themeTag": "STRONG TOWER",
      "reference": "Proverbs 18:10 (NKJV)",
      "verseText": "“The name of the Lord is a strong tower; the righteous run to it and are safe.”",
      "reflection": "When stress or temptation surges, run to the Strong Tower first—five seconds of calling on God shifts the entire battle.",
      "prayerFocus": "You are my Strong Tower; I run to You first whenever pressure rises."
    },
    {
      "themeTag": "IRON SHARPENS IRON",
      "reference": "Proverbs 27:17 (NKJV)",
      "verseText": "“As iron sharpens iron, so a man sharpens the countenance of his friend.”",
      "reflection": "Real conversation and shared purpose sharpen us; passive scrolling dulls our edge. Invest in sharpening craft and friendships today.",
      "prayerFocus": "Sharpen my mind and let my life encourage everyone I work beside today."
    },
    {
      "themeTag": "CLEAR VISION & RESTRAINT",
      "reference": "Proverbs 29:18 (NKJV)",
      "verseText": "“Where there is no revelation, the people cast off restraint; but happy is he who keeps the law.”",
      "reflection": "Discipline feels easy when your vision is clear and miserable when you forget your 'why.' Remember who you are building for.",
      "prayerFocus": "Keep Your vision crystal clear before me so joyful discipline comes naturally."
    },
    {
      "themeTag": "QUIETNESS & CONFIDENCE",
      "reference": "Isaiah 30:15 (NKJV)",
      "verseText": "“For thus says the Lord God… ‘In returning and rest you shall be saved; in quietness and confidence shall be your strength.’”",
      "reflection": "Notice the pairing: quietness and confidence. Turning down the volume of digital noise directly turns up calm inner strength.",
      "prayerFocus": "Restore my strength right now in quietness and unshakeable confidence in You."
    },
    {
      "themeTag": "FEAR NOT",
      "reference": "Isaiah 41:10 (NKJV)",
      "verseText": "“Fear not, for I am with you; be not dismayed, for I am your God. I will strengthen you, yes, I will help you…”",
      "reflection": "Whatever task feels intimidating on your desk right now, you aren't facing it solo. God promises concrete strength and help.",
      "prayerFocus": "Thank You for standing right with me to help and strengthen me today."
    },
    {
      "themeTag": "NEW THINGS",
      "reference": "Isaiah 43:18–19 (NKJV)",
      "verseText": "“Behold, I will do a new thing, now it shall spring forth; shall you not know it? I will even make a road in the wilderness…”",
      "reflection": "Old distracted patterns do not define your future. God delights in carving brand-new pathways of focus and growth.",
      "prayerFocus": "Carve new, life-giving habits in me where old distractions used to rule."
    },
    {
      "themeTag": "FUTURE AND HOPE",
      "reference": "Jeremiah 29:11–13 (NKJV)",
      "verseText": "“And you will seek Me and find Me, when you search for Me with all your heart.”",
      "reflection": "Half-hearted seeking gets drowned out by constant pings; wholehearted attention discovers God near and full of hope.",
      "prayerFocus": "Give me an undivided heart to seek You and walk confidently in Your hope."
    },
    {
      "themeTag": "UNFAILING WATER",
      "reference": "Jeremiah 17:7–8 (NKJV)",
      "verseText": "“Blessed is the man who trusts in the Lord… He shall not fear when heat comes, but its leaf will be green… nor will cease from yielding fruit.”",
      "reflection": "Even in busy, high-heat seasons, a life rooted in trust stays green and keeps yielding steady fruit without burning out.",
      "prayerFocus": "Keep my soul green, unhurried, and fruitful even in busy seasons."
    },
    {
      "themeTag": "HUMBLE WALK",
      "reference": "Micah 6:8 (NKJV)",
      "verseText": "“And what does the Lord require of you but to do justly, to love mercy, and to walk humbly with your God?”",
      "reflection": "Complexity breeds paralysis. Simplify today down to doing right, showing kindness, and walking humbly with God in your work.",
      "prayerFocus": "Simplify my focus today: help me act justly, love mercy, and walk with You."
    },
    {
      "themeTag": "GENTLE REST",
      "reference": "Matthew 11:28–29 (NKJV)",
      "verseText": "“Come to Me, all you who labor and are heavy laden, and I will give you rest. Take My yoke upon you and learn from Me… and you will find rest for your souls.”",
      "reflection": "Phone breaks rarely rest the soul—they just distract it briefly. Stepping into Christ's unhurried yoke brings deep soul rest even while working.",
      "prayerFocus": "Jesus, teach me to work in Your easy, unhurried rhythm of grace today."
    },
    {
      "themeTag": "FAITHFUL IN LITTLE",
      "reference": "Luke 16:10 (NKJV)",
      "verseText": "“He who is faithful in what is least is faithful also in much…”",
      "reflection": "Stewarding the next fifteen minutes faithfully looks small, yet faithfulness in small blocks is the exact training ground for great trust.",
      "prayerFocus": "Make me faithful with small blocks of time so You can entrust me with more."
    },
    {
      "themeTag": "ABIDING FRUIT",
      "reference": "John 15:5 (NKJV)",
      "verseText": "“I am the vine, you are the branches. He who abides in Me, and I in him, bears much fruit; for without Me you can do nothing.”",
      "reflection": "Branches don't strain in anxiety—they stay connected to the Vine. Abide closely in Christ as you move into your next task.",
      "prayerFocus": "Keep me abiding quietly in You so my life bears lasting fruit today."
    },
    {
      "themeTag": "OVERCOMING PEACE",
      "reference": "John 16:33 (NKJV)",
      "verseText": "“These things I have spoken to you, that in Me you may have peace. In the world you will have tribulation; but be of good cheer, I have overcome the world.”",
      "reflection": "You don't need an algorithm to cheer you up when stress hits. Christ's victory gives you real reason for calm, resilient cheer.",
      "prayerFocus": "Fill me with quiet confidence and good cheer rooted in Your peace."
    },
    {
      "themeTag": "OVERFLOWING HOPE",
      "reference": "Romans 15:13 (NKJV)",
      "verseText": "“Now may the God of hope fill you with all joy and peace in believing, that you may abound in hope by the power of the Holy Spirit.”",
      "reflection": "Notice where joy and peace come from: trusting God—not refreshing feeds. Step back into your day overflowing with quiet hope.",
      "prayerFocus": "God of hope, fill me right now with fresh joy and peace as I trust You."
    },
    {
      "themeTag": "GENEROUS WISDOM",
      "reference": "James 1:5 (NKJV)",
      "verseText": "“If any of you lacks wisdom, let him ask of God, who gives to all liberally and without reproach, and it will be given to him.”",
      "reflection": "Stuck on a tough problem at work or school? Before reaching for a distraction, ask God plainly for wisdom—He gives generously!",
      "prayerFocus": "Grant me clear, creative wisdom for the exact problem I am solving next."
    }
  ],
  "languages": {
    "SPANISH": [
      {
        "language": "SPANISH",
        "categoryTag": "DAILY FOCUS",
        "phrase": "Paso a paso",
        "pronunciation": "PAH-soh ah PAH-soh",
        "englishMeaning": "Step by step",
        "exampleSentence": "Vamos a lograrlo paso a paso.",
        "exampleTranslation": "We are going to achieve it step by step.",
        "quizOptions": [
          "Step by step",
          "Side by side",
          "Time after time"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "ENCOURAGEMENT",
        "phrase": "Vale la pena",
        "pronunciation": "BAH-leh lah PEH-nah",
        "englishMeaning": "It is worth it",
        "exampleSentence": "El esfuerzo de hoy vale la pena.",
        "exampleTranslation": "Today's effort is worth it.",
        "quizOptions": [
          "It is too late",
          "It is worth it",
          "Wait a moment"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "INTENTIONALITY",
        "phrase": "Aprovechar el día",
        "pronunciation": "ah-proh-beh-CHAR el DEE-ah",
        "englishMeaning": "Make the most of the day",
        "exampleSentence": "Quiero aprovechar el día sin distracciones.",
        "exampleTranslation": "I want to make the most of the day without distractions.",
        "quizOptions": [
          "Close the window",
          "Remember yesterday",
          "Make the most of the day"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "ESSENTIAL",
        "phrase": "En seguida vuelvo",
        "pronunciation": "en seh-GEE-dah BWEL-boh",
        "englishMeaning": "I will be right back",
        "exampleSentence": "Termino esta tarea y en seguida vuelvo.",
        "exampleTranslation": "I'll finish this task and be right back.",
        "quizOptions": [
          "I will be right back",
          "I completely agree",
          "Have a safe trip"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "CONVERSATION",
        "phrase": "Poco a poco",
        "pronunciation": "POH-koh ah POH-koh",
        "englishMeaning": "Little by little",
        "exampleSentence": "Poco a poco se llega lejos.",
        "exampleTranslation": "Little by little one goes far.",
        "quizOptions": [
          "Once in a while",
          "Little by little",
          "More or less"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "DAILY FOCUS",
        "phrase": "Manos a la obra",
        "pronunciation": "MAH-nohs ah lah OH-brah",
        "englishMeaning": "Let's get to work",
        "exampleSentence": "El plan está listo, ¡manos a la obra!",
        "exampleTranslation": "The plan is ready, let's get to work!",
        "quizOptions": [
          "Wash your hands",
          "See you tonight",
          "Let's get to work"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "GREETING",
        "phrase": "¿Cómo te va?",
        "pronunciation": "KOH-moh teh BAH",
        "englishMeaning": "How is it going?",
        "exampleSentence": "Hola amigo, ¿cómo te va hoy?",
        "exampleTranslation": "Hi friend, how is it going today?",
        "quizOptions": [
          "How is it going?",
          "Where do you live?",
          "What time is it?"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "GRATITUDE",
        "phrase": "Te lo agradezco",
        "pronunciation": "teh loh ah-grah-DEHS-koh",
        "englishMeaning": "I appreciate it",
        "exampleSentence": "Te lo agradezco de todo corazón.",
        "exampleTranslation": "I appreciate it with all my heart.",
        "quizOptions": [
          "I forgot about it",
          "I appreciate it",
          "Let me think first"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "MINDSET",
        "phrase": "No te rindas",
        "pronunciation": "noh teh REEN-dahs",
        "englishMeaning": "Do not give up",
        "exampleSentence": "Sigue adelante y no te rindas.",
        "exampleTranslation": "Keep moving forward and do not give up.",
        "quizOptions": [
          "Do not be late",
          "Do not look back",
          "Do not give up"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "CLARITY",
        "phrase": "Sin lugar a dudas",
        "pronunciation": "seen loo-GAR ah DOO-dahs",
        "englishMeaning": "Without a doubt",
        "exampleSentence": "Esta es, sin lugar a dudas, la mejor opción.",
        "exampleTranslation": "This is, without a doubt, the best option.",
        "quizOptions": [
          "Without a doubt",
          "Out of nowhere",
          "For the first time"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "EVERYDAY",
        "phrase": "Por supuesto",
        "pronunciation": "por soo-PWES-toh",
        "englishMeaning": "Of course",
        "exampleSentence": "Por supuesto que podemos empezar ahora.",
        "exampleTranslation": "Of course we can start now.",
        "quizOptions": [
          "By accident",
          "Of course",
          "Maybe tomorrow"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "TIME",
        "phrase": "A tiempo",
        "pronunciation": "ah TYEM-poh",
        "englishMeaning": "On time",
        "exampleSentence": "Terminamos el proyecto justo a tiempo.",
        "exampleTranslation": "We finished the project right on time.",
        "quizOptions": [
          "Out of time",
          "Long ago",
          "On time"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "CONVERSATION",
        "phrase": "¿Qué tal todo?",
        "pronunciation": "keh TAHL TOH-doh",
        "englishMeaning": "How is everything?",
        "exampleSentence": "¿Qué tal todo en tu trabajo?",
        "exampleTranslation": "How is everything at your job?",
        "quizOptions": [
          "How is everything?",
          "How much does it cost?",
          "Who is calling?"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "ENCOURAGEMENT",
        "phrase": "Sigue así",
        "pronunciation": "SEE-geh ah-SEE",
        "englishMeaning": "Keep it up",
        "exampleSentence": "Estás mejorando mucho, ¡sigue así!",
        "exampleTranslation": "You are improving a lot, keep it up!",
        "quizOptions": [
          "Turn right here",
          "Keep it up",
          "Wait outside"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "FOCUS",
        "phrase": "Presta atención",
        "pronunciation": "PRES-tah ah-ten-SYON",
        "englishMeaning": "Pay attention",
        "exampleSentence": "Presta atención a los pequeños detalles.",
        "exampleTranslation": "Pay attention to the small details.",
        "quizOptions": [
          "Ask a question",
          "Take a break",
          "Pay attention"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "POLITENESS",
        "phrase": "Con mucho gusto",
        "pronunciation": "kohn MOO-choh GOOS-toh",
        "englishMeaning": "With pleasure",
        "exampleSentence": "Con mucho gusto te ayudo con eso.",
        "exampleTranslation": "I'll gladly help you with that.",
        "quizOptions": [
          "With pleasure",
          "With great care",
          "In a big hurry"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "REFLECTION",
        "phrase": "Vale más tarde que nunca",
        "pronunciation": "BAH-leh mahs TAR-deh keh NOON-kah",
        "englishMeaning": "Better late than never",
        "exampleSentence": "Empezar hoy vale más tarde que nunca.",
        "exampleTranslation": "Starting today is better late than never.",
        "quizOptions": [
          "Early to bed and early to rise",
          "Better late than never",
          "Actions speak louder than words"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "EVERYDAY",
        "phrase": "De vez en cuando",
        "pronunciation": "deh BEHS en KWAN-doh",
        "englishMeaning": "From time to time",
        "exampleSentence": "Descanso en silencio de vez en cuando.",
        "exampleTranslation": "I rest in silence from time to time.",
        "quizOptions": [
          "From start to finish",
          "Every single morning",
          "From time to time"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "DECISION",
        "phrase": "Depende de ti",
        "pronunciation": "deh-PEN-deh deh TEE",
        "englishMeaning": "It is up to you",
        "exampleSentence": "El próximo paso depende de ti.",
        "exampleTranslation": "The next step is up to you.",
        "quizOptions": [
          "It is up to you",
          "It belongs to me",
          "It happened yesterday"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "CALM",
        "phrase": "Tómalo con calma",
        "pronunciation": "TOH-mah-loh kohn KAHL-mah",
        "englishMeaning": "Take it easy / calmly",
        "exampleSentence": "Respira hondo y tómalo con calma.",
        "exampleTranslation": "Breathe deeply and take it calmly.",
        "quizOptions": [
          "Take it home with you",
          "Take it easy / calmly",
          "Write it down quickly"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "CLARITY",
        "phrase": "Tiene sentido",
        "pronunciation": "TYEH-neh sen-TEE-doh",
        "englishMeaning": "It makes sense",
        "exampleSentence": "Tu explicación tiene mucho sentido.",
        "exampleTranslation": "Your explanation makes a lot of sense.",
        "quizOptions": [
          "It takes patience",
          "It sounds loud",
          "It makes sense"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "ACTION",
        "phrase": "Ahora mismo",
        "pronunciation": "ah-OH-rah MEES-moh",
        "englishMeaning": "Right now",
        "exampleSentence": "Voy a terminar esto ahora mismo.",
        "exampleTranslation": "I am going to finish this right now.",
        "quizOptions": [
          "Right now",
          "Next week",
          "Last night"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "EVERYDAY",
        "phrase": "Me doy cuenta",
        "pronunciation": "meh DOY KWEN-tah",
        "englishMeaning": "I realize",
        "exampleSentence": "Ahora me doy cuenta de lo importante que es.",
        "exampleTranslation": "Now I realize how important it is.",
        "quizOptions": [
          "I lost count",
          "I realize",
          "I agree with them"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "PURPOSE",
        "phrase": "Con propósito",
        "pronunciation": "kohn proh-POH-see-toh",
        "englishMeaning": "With purpose",
        "exampleSentence": "Vivamos cada hora con propósito.",
        "exampleTranslation": "Let's live every hour with purpose.",
        "quizOptions": [
          "Without permission",
          "By surprise",
          "With purpose"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "CONVERSATION",
        "phrase": "No pasa nada",
        "pronunciation": "noh PAH-sah NAH-dah",
        "englishMeaning": "No problem / It's fine",
        "exampleSentence": "Tranquilo, no pasa nada, sigamos.",
        "exampleTranslation": "Relax, it's fine, let's continue.",
        "quizOptions": [
          "No problem / It's fine",
          "Nothing is left",
          "Nobody is home"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "WISDOM",
        "phrase": "Cada día cuenta",
        "pronunciation": "KAH-dah DEE-ah KWEN-tah",
        "englishMeaning": "Every day counts",
        "exampleSentence": "Cuando aprendes algo nuevo, cada día cuenta.",
        "exampleTranslation": "When you learn something new, every day counts.",
        "quizOptions": [
          "Every night is cold",
          "Every day counts",
          "Every book is long"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "COURTESY",
        "phrase": "Que tengas buen día",
        "pronunciation": "keh TEN-gahs bwen DEE-ah",
        "englishMeaning": "Have a good day",
        "exampleSentence": "¡Gracias por todo, que tengas buen día!",
        "exampleTranslation": "Thanks for everything, have a good day!",
        "quizOptions": [
          "Where were you today?",
          "See you next month",
          "Have a good day"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "GROWTH",
        "phrase": "Aprender de nuevo",
        "pronunciation": "ah-pren-DER deh NWEH-boh",
        "englishMeaning": "To learn anew",
        "exampleSentence": "Nunca es tarde para aprender de nuevo.",
        "exampleTranslation": "It is never too late to learn anew.",
        "quizOptions": [
          "To learn anew",
          "To forget the lesson",
          "To buy a notebook"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "COMMITMENT",
        "phrase": "Palabra cumplida",
        "pronunciation": "pah-LAH-brah koom-PLEE-dah",
        "englishMeaning": "A promise kept",
        "exampleSentence": "Una meta terminada es palabra cumplida.",
        "exampleTranslation": "A finished goal is a promise kept.",
        "quizOptions": [
          "A spoken secret",
          "A promise kept",
          "A difficult word"
        ]
      },
      {
        "language": "SPANISH",
        "categoryTag": "MINDSET",
        "phrase": "Todo a su tiempo",
        "pronunciation": "TOH-doh ah soo TYEM-poh",
        "englishMeaning": "Everything in its own time",
        "exampleSentence": "Ten paciencia, todo llega a su tiempo.",
        "exampleTranslation": "Have patience, everything arrives in its own time.",
        "quizOptions": [
          "Everything is expensive",
          "Everyone is invited",
          "Everything in its own time"
        ]
      }
    ],
    "FRENCH": [
      {
        "language": "FRENCH",
        "categoryTag": "DAILY FOCUS",
        "phrase": "Petit à petit",
        "pronunciation": "puh-TEE tah puh-TEE",
        "englishMeaning": "Little by little",
        "exampleSentence": "Petit à petit, l'oiseau fait son nid.",
        "exampleTranslation": "Little by little, the bird builds its nest.",
        "quizOptions": [
          "Little by little",
          "All at once",
          "Sooner or later"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "ENCOURAGEMENT",
        "phrase": "Ça vaut le coup",
        "pronunciation": "sah voh luh KOO",
        "englishMeaning": "It is worth it",
        "exampleSentence": "Reste concentré, ça vaut vraiment le coup.",
        "exampleTranslation": "Stay focused, it is really worth it.",
        "quizOptions": [
          "It is raining outside",
          "It is worth it",
          "What time is it"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "ACTION",
        "phrase": "Allons-y maintenant",
        "pronunciation": "ah-lohn-ZEE man-tuh-NAHN",
        "englishMeaning": "Let's go right now",
        "exampleSentence": "Le plan est prêt, allons-y maintenant.",
        "exampleTranslation": "The plan is ready, let's go right now.",
        "quizOptions": [
          "See you tomorrow",
          "Thank you kindly",
          "Let's go right now"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "MINDSET",
        "phrase": "N'abandonne jamais",
        "pronunciation": "nah-bahn-DOHN zhah-MEH",
        "englishMeaning": "Never give up",
        "exampleSentence": "Continue ton effort, n'abandonne jamais.",
        "exampleTranslation": "Continue your effort, never give up.",
        "quizOptions": [
          "Never give up",
          "Never arrive late",
          "Do not forget my name"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "CALM",
        "phrase": "Prends ton temps",
        "pronunciation": "prahn tohn TAHN",
        "englishMeaning": "Take your time",
        "exampleSentence": "Respire calmement et prends ton temps.",
        "exampleTranslation": "Breathe calmly and take your time.",
        "quizOptions": [
          "Take my umbrella",
          "Take your time",
          "Check the clock"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "EVERYDAY",
        "phrase": "Tout de suite",
        "pronunciation": "too duh SWEET",
        "englishMeaning": "Right away",
        "exampleSentence": "Je commence cette tâche tout de suite.",
        "exampleTranslation": "I am starting this task right away.",
        "quizOptions": [
          "All night long",
          "Far from here",
          "Right away"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "GRATITUDE",
        "phrase": "Je vous remercie",
        "pronunciation": "zhuh voo ruh-mer-SEE",
        "englishMeaning": "I thank you",
        "exampleSentence": "Je vous remercie pour votre patience.",
        "exampleTranslation": "I thank you for your patience.",
        "quizOptions": [
          "I thank you",
          "I am looking for you",
          "I remember that day"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "CONVERSATION",
        "phrase": "Comment ça se passe ?",
        "pronunciation": "koh-MAHN sah suh PAHS",
        "englishMeaning": "How is it going?",
        "exampleSentence": "Comment ça se passe avec ton projet ?",
        "exampleTranslation": "How is it going with your project?",
        "quizOptions": [
          "Where is the exit?",
          "How is it going?",
          "How much is the ticket?"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "CLARITY",
        "phrase": "Sans aucun doute",
        "pronunciation": "sahn zoh-KUHN DOOT",
        "englishMeaning": "Without any doubt",
        "exampleSentence": "C'est sans aucun doute la bonne décision.",
        "exampleTranslation": "It is without any doubt the right decision.",
        "quizOptions": [
          "Without any money",
          "Under the table",
          "Without any doubt"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "POLITENESS",
        "phrase": "Avec grand plaisir",
        "pronunciation": "ah-VEK grahn pleh-ZEER",
        "englishMeaning": "With great pleasure",
        "exampleSentence": "Avec grand plaisir, je peux t'aider.",
        "exampleTranslation": "With great pleasure, I can help you.",
        "quizOptions": [
          "With great pleasure",
          "With great difficulty",
          "In the morning"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "FOCUS",
        "phrase": "Étape par étape",
        "pronunciation": "ay-TAHP par ay-TAHP",
        "englishMeaning": "Step by step",
        "exampleSentence": "Nous avançons étape par étape.",
        "exampleTranslation": "We move forward step by step.",
        "quizOptions": [
          "Door to door",
          "Step by step",
          "Word for word"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "EVERYDAY",
        "phrase": "De temps en temps",
        "pronunciation": "duh TAHN zahn TAHN",
        "englishMeaning": "From time to time",
        "exampleSentence": "Je fais une pause calme de temps en temps.",
        "exampleTranslation": "I take a quiet break from time to time.",
        "quizOptions": [
          "From morning till night",
          "Ahead of schedule",
          "From time to time"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "ENCOURAGEMENT",
        "phrase": "Bon courage !",
        "pronunciation": "bohn koo-RAHZH",
        "englishMeaning": "Keep strong / Good luck!",
        "exampleSentence": "Bon courage pour ta séance d'étude !",
        "exampleTranslation": "Good luck with your study session!",
        "quizOptions": [
          "Keep strong / Good luck!",
          "Good evening friend!",
          "Safe travels home!"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "DECISION",
        "phrase": "Ça dépend de toi",
        "pronunciation": "sah day-PAHN duh TWAH",
        "englishMeaning": "It depends on you",
        "exampleSentence": "La suite de la journée dépend de toi.",
        "exampleTranslation": "The rest of the day depends on you.",
        "quizOptions": [
          "It belongs to us",
          "It depends on you",
          "It looks like snow"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "CLARITY",
        "phrase": "Tout est clair",
        "pronunciation": "too teh KLER",
        "englishMeaning": "Everything is clear",
        "exampleSentence": "Maintenant l'objectif est simple et tout est clair.",
        "exampleTranslation": "Now the goal is simple and everything is clear.",
        "quizOptions": [
          "Everything is closed",
          "Everyone has arrived",
          "Everything is clear"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "INTENTIONALITY",
        "phrase": "Profiter du moment",
        "pronunciation": "proh-fee-TAY doo moh-MAHN",
        "englishMeaning": "Make the most of the moment",
        "exampleSentence": "Il faut profiter du moment présent.",
        "exampleTranslation": "One must make the most of the present moment.",
        "quizOptions": [
          "Make the most of the moment",
          "Wait for the train",
          "Change the schedule"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "CONVERSATION",
        "phrase": "Pas de souci",
        "pronunciation": "pah duh soo-SEE",
        "englishMeaning": "No worries",
        "exampleSentence": "Pas de souci, on reprend tranquillement.",
        "exampleTranslation": "No worries, let's resume calmly.",
        "quizOptions": [
          "Not enough time",
          "No worries",
          "No more coffee"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "WISDOM",
        "phrase": "Chaque heure compte",
        "pronunciation": "shahk UHR KOHNT",
        "englishMeaning": "Every hour counts",
        "exampleSentence": "Quand on construit un rêve, chaque heure compte.",
        "exampleTranslation": "When building a dream, every hour counts.",
        "quizOptions": [
          "Every door is locked",
          "Every question is easy",
          "Every hour counts"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "MINDSET",
        "phrase": "Garde le cap",
        "pronunciation": "gard luh KAHP",
        "englishMeaning": "Stay the course",
        "exampleSentence": "Malgré les distractions, garde le cap.",
        "exampleTranslation": "Despite distractions, stay the course.",
        "quizOptions": [
          "Stay the course",
          "Close the book",
          "Keep the receipt"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "EVERYDAY",
        "phrase": "À tout à l'heure",
        "pronunciation": "ah too tah LUHR",
        "englishMeaning": "See you very soon",
        "exampleSentence": "Je finis ce chapitre, à tout à l'heure !",
        "exampleTranslation": "I'm finishing this chapter, see you soon!",
        "quizOptions": [
          "See you last year",
          "See you very soon",
          "Until midnight"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "REFLECTION",
        "phrase": "Je me rends compte",
        "pronunciation": "zhuh muh rahn KOHNT",
        "englishMeaning": "I realize",
        "exampleSentence": "Je me rends compte de la valeur du silence.",
        "exampleTranslation": "I realize the value of silence.",
        "quizOptions": [
          "I am counting the pages",
          "I forgot my keys",
          "I realize"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "ACTION",
        "phrase": "Mettons-nous au travail",
        "pronunciation": "meh-tohn NOO oh trah-VYE",
        "englishMeaning": "Let's get to work",
        "exampleSentence": "Tout est prêt, mettons-nous au travail.",
        "exampleTranslation": "Everything is ready, let's get to work.",
        "quizOptions": [
          "Let's get to work",
          "Let's go to sleep",
          "Let's order lunch"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "COURTESY",
        "phrase": "Bonne journée",
        "pronunciation": "bohn zhoor-NAY",
        "englishMeaning": "Have a wonderful day",
        "exampleSentence": "Merci beaucoup et très bonne journée !",
        "exampleTranslation": "Thank you very much and have a great day!",
        "quizOptions": [
          "Happy birthday",
          "Have a wonderful day",
          "Good night everyone"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "STEADINESS",
        "phrase": "Doucement mais sûrement",
        "pronunciation": "doos-MAHN meh soor-MAHN",
        "englishMeaning": "Slowly but surely",
        "exampleSentence": "On progresse doucement mais sûrement.",
        "exampleTranslation": "We progress slowly but surely.",
        "quizOptions": [
          "Loudly and clearly",
          "Quickly and carelessly",
          "Slowly but surely"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "ESSENTIAL",
        "phrase": "C'est l'essentiel",
        "pronunciation": "seh leh-sahn-SYEL",
        "englishMeaning": "That is the essential thing",
        "exampleSentence": "Avancer chaque jour, c'est l'essentiel.",
        "exampleTranslation": "Moving forward each day, that's the essential thing.",
        "quizOptions": [
          "That is the essential thing",
          "That is impossible",
          "That is too expensive"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "CONFIDENCE",
        "phrase": "J'ai confiance",
        "pronunciation": "zhay kohn-FYAHNS",
        "englishMeaning": "I am confident",
        "exampleSentence": "J'ai confiance en cette méthode de travail.",
        "exampleTranslation": "I am confident in this way of working.",
        "quizOptions": [
          "I am hungry",
          "I am confident",
          "I am lost here"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "CLARITY",
        "phrase": "Ça a du sens",
        "pronunciation": "sah ah doo SAHNS",
        "englishMeaning": "That makes sense",
        "exampleSentence": "Ton idée est simple et ça a du sens.",
        "exampleTranslation": "Your idea is simple and makes sense.",
        "quizOptions": [
          "That makes noise",
          "That takes weeks",
          "That makes sense"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "COMMITMENT",
        "phrase": "Tenir parole",
        "pronunciation": "tuh-NEER pah-ROHL",
        "englishMeaning": "To keep one's word",
        "exampleSentence": "Finir ce qu'on commence, c'est tenir parole.",
        "exampleTranslation": "Finishing what we start is keeping our word.",
        "quizOptions": [
          "To keep one's word",
          "To whisper softly",
          "To write a letter"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "EVERYDAY",
        "phrase": "Bien entendu",
        "pronunciation": "byan ahn-tahn-DOO",
        "englishMeaning": "Of course / Certainly",
        "exampleSentence": "Bien entendu, la priorité passe d'abord.",
        "exampleTranslation": "Of course, the priority comes first.",
        "quizOptions": [
          "Hard to hear",
          "Of course / Certainly",
          "Never heard of it"
        ]
      },
      {
        "language": "FRENCH",
        "categoryTag": "RENEWAL",
        "phrase": "Un nouveau départ",
        "pronunciation": "uhn noo-VOH day-PAR",
        "englishMeaning": "A fresh start",
        "exampleSentence": "Chaque matin offre un nouveau départ.",
        "exampleTranslation": "Every morning offers a fresh start.",
        "quizOptions": [
          "A late arrival",
          "A long detour",
          "A fresh start"
        ]
      }
    ],
    "GERMAN": [
      {
        "language": "GERMAN",
        "categoryTag": "DAILY FOCUS",
        "phrase": "Schritt für Schritt",
        "pronunciation": "SHRIT fyoor SHRIT",
        "englishMeaning": "Step by step",
        "exampleSentence": "Wir kommen Schritt für Schritt ans Ziel.",
        "exampleTranslation": "We reach the goal step by step.",
        "quizOptions": [
          "Step by step",
          "Day and night",
          "Left and right"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "ENCOURAGEMENT",
        "phrase": "Es lohnt sich",
        "pronunciation": "es LOHNT zikh",
        "englishMeaning": "It pays off / is worth it",
        "exampleSentence": "Tiefe Konzentration lohnt sich immer.",
        "exampleTranslation": "Deep concentration always pays off.",
        "quizOptions": [
          "It is closed today",
          "It pays off / is worth it",
          "Please repeat that"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "PERSEVERANCE",
        "phrase": "Bleib dran",
        "pronunciation": "BLYBE drahn",
        "englishMeaning": "Stick with it",
        "exampleSentence": "Du machst Fortschritte — bleib dran!",
        "exampleTranslation": "You're making progress — stick with it!",
        "quizOptions": [
          "Turn around",
          "Take a seat",
          "Stick with it"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "ACTION",
        "phrase": "Fangen wir an",
        "pronunciation": "FAHN-gen veer AHN",
        "englishMeaning": "Let's get started",
        "exampleSentence": "Alles ist bereit, fangen wir an.",
        "exampleTranslation": "Everything is ready, let's get started.",
        "quizOptions": [
          "Let's get started",
          "Let's stop here",
          "Let's wait outside"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "CALM",
        "phrase": "Immer mit der Ruhe",
        "pronunciation": "IM-mer mit der ROO-eh",
        "englishMeaning": "Calm and steady / Take it easy",
        "exampleSentence": "Atme tief durch — immer mit der Ruhe.",
        "exampleTranslation": "Take a deep breath — calm and steady.",
        "quizOptions": [
          "Always on Monday",
          "Calm and steady / Take it easy",
          "Run as fast as possible"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "CLARITY",
        "phrase": "Ohne Zweifel",
        "pronunciation": "OH-neh TSVY-fel",
        "englishMeaning": "Without a doubt",
        "exampleSentence": "Das ist ohne Zweifel die beste Lösung.",
        "exampleTranslation": "That is without a doubt the best solution.",
        "quizOptions": [
          "Without a ticket",
          "Behind the house",
          "Without a doubt"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "EVERYDAY",
        "phrase": "Nach und nach",
        "pronunciation": "nahkh oont NAHKH",
        "englishMeaning": "Gradually / Little by little",
        "exampleSentence": "Nach und nach wird die Aufgabe leichter.",
        "exampleTranslation": "Little by little the task gets easier.",
        "quizOptions": [
          "Gradually / Little by little",
          "Up and down",
          "Back and forth"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "GRATITUDE",
        "phrase": "Vielen Dank dafür",
        "pronunciation": "FEE-len dahnk dah-FYOOR",
        "englishMeaning": "Many thanks for that",
        "exampleSentence": "Vielen Dank dafür, das hilft mir sehr.",
        "exampleTranslation": "Many thanks for that, it helps me a lot.",
        "quizOptions": [
          "Sorry for the delay",
          "Many thanks for that",
          "Where is the train"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "MINDSET",
        "phrase": "Gib nicht auf",
        "pronunciation": "gip nikht OWF",
        "englishMeaning": "Do not give up",
        "exampleSentence": "Das Ziel ist nah, gib nicht auf!",
        "exampleTranslation": "The goal is close, do not give up!",
        "quizOptions": [
          "Do not open the door",
          "Do not speak loudly",
          "Do not give up"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "TIME",
        "phrase": "Rechtzeitig fertig",
        "pronunciation": "REKHT-tsy-tikh FER-tikh",
        "englishMeaning": "Finished on time",
        "exampleSentence": "Ohne Ablenkung bin ich rechtzeitig fertig.",
        "exampleTranslation": "Without distraction I finish on time.",
        "quizOptions": [
          "Finished on time",
          "Completely forgotten",
          "Broken in half"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "CONVERSATION",
        "phrase": "Wie läuft es?",
        "pronunciation": "vee LOYFT es",
        "englishMeaning": "How is it going?",
        "exampleSentence": "Hallo! Wie läuft es heute bei dir?",
        "exampleTranslation": "Hello! How is it going with you today?",
        "quizOptions": [
          "What does it cost?",
          "How is it going?",
          "Who lives there?"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "POLITENESS",
        "phrase": "Sehr gerne",
        "pronunciation": "zair GAIR-neh",
        "englishMeaning": "Very gladly / You're welcome",
        "exampleSentence": "Sehr gerne helfe ich dir dabei.",
        "exampleTranslation": "I'll very gladly help you with that.",
        "quizOptions": [
          "Very difficult",
          "Far too late",
          "Very gladly / You're welcome"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "CLARITY",
        "phrase": "Das ergibt Sinn",
        "pronunciation": "dahs air-GIPT ZIN",
        "englishMeaning": "That makes sense",
        "exampleSentence": "Dein Plan ist klar und ergibt Sinn.",
        "exampleTranslation": "Your plan is clear and makes sense.",
        "quizOptions": [
          "That makes sense",
          "That makes noise",
          "That takes years"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "INTENTIONALITY",
        "phrase": "Den Tag nutzen",
        "pronunciation": "den TAHK NOOT-tsen",
        "englishMeaning": "Make good use of the day",
        "exampleSentence": "Ich möchte den Tag sinnvoll nutzen.",
        "exampleTranslation": "I want to make meaningful use of the day.",
        "quizOptions": [
          "Count the stars",
          "Make good use of the day",
          "Close the shop"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "EVERYDAY",
        "phrase": "Ab und zu",
        "pronunciation": "ahp oont TSOO",
        "englishMeaning": "Now and then",
        "exampleSentence": "Ab und zu mache ich eine stille Pause.",
        "exampleTranslation": "Now and then I take a quiet break.",
        "quizOptions": [
          "Inside and out",
          "Above and below",
          "Now and then"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "FOCUS",
        "phrase": "Eins nach dem anderen",
        "pronunciation": "ayns nahkh dem AHN-deh-ren",
        "englishMeaning": "One thing after another",
        "exampleSentence": "Kein Stress — eins nach dem anderen.",
        "exampleTranslation": "No stress — one thing after another.",
        "quizOptions": [
          "One thing after another",
          "All at the same time",
          "Nothing left to do"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "DECISION",
        "phrase": "Es liegt an dir",
        "pronunciation": "es LEEKT ahn DEER",
        "englishMeaning": "It is up to you",
        "exampleSentence": "Der nächste Schritt liegt ganz an dir.",
        "exampleTranslation": "The next step is entirely up to you.",
        "quizOptions": [
          "It lies on the table",
          "It is up to you",
          "It belongs to him"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "ENCOURAGEMENT",
        "phrase": "Weiter so!",
        "pronunciation": "VY-ter ZOH",
        "englishMeaning": "Keep going like that!",
        "exampleSentence": "Starke Arbeit heute — weiter so!",
        "exampleTranslation": "Strong work today — keep going like that!",
        "quizOptions": [
          "Turn left here!",
          "Come back later!",
          "Keep going like that!"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "ACTION",
        "phrase": "Jetzt sofort",
        "pronunciation": "yetst zoh-FORT",
        "englishMeaning": "Right this instant",
        "exampleSentence": "Ich erledige den wichtigsten Punkt jetzt sofort.",
        "exampleTranslation": "I'll handle the top item right this instant.",
        "quizOptions": [
          "Right this instant",
          "Maybe next month",
          "Yesterday evening"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "CONVERSATION",
        "phrase": "Kein Problem",
        "pronunciation": "kyne proh-BLEHM",
        "englishMeaning": "No problem",
        "exampleSentence": "Kein Problem, wir schaffen das zusammen.",
        "exampleTranslation": "No problem, we'll get it done together.",
        "quizOptions": [
          "No entrance",
          "No problem",
          "No idea at all"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "WISDOM",
        "phrase": "Jede Stunde zählt",
        "pronunciation": "YAY-deh SHTOON-deh TSEHLT",
        "englishMeaning": "Every hour counts",
        "exampleSentence": "Für große Ziele zählt jede konzentrierte Stunde.",
        "exampleTranslation": "For big goals every focused hour counts.",
        "quizOptions": [
          "Every clock is slow",
          "Every room is full",
          "Every hour counts"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "COURTESY",
        "phrase": "Schönen Tag noch",
        "pronunciation": "SHUR-nen tahk NOHKH",
        "englishMeaning": "Have a nice day",
        "exampleSentence": "Bis morgen und einen schönen Tag noch!",
        "exampleTranslation": "See you tomorrow and have a nice day!",
        "quizOptions": [
          "Have a nice day",
          "Good appetite",
          "Happy New Year"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "MINDSET",
        "phrase": "Klare Gedanken",
        "pronunciation": "KLAH-reh geh-DAHN-ken",
        "englishMeaning": "Clear thoughts",
        "exampleSentence": "Stille bringt mir wieder klare Gedanken.",
        "exampleTranslation": "Silence brings me clear thoughts again.",
        "quizOptions": [
          "Loud music",
          "Clear thoughts",
          "Heavy luggage"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "COMMITMENT",
        "phrase": "Wort halten",
        "pronunciation": "VORT HAHL-ten",
        "englishMeaning": "To keep one's word",
        "exampleSentence": "Ein Versprechen an sich selbst heißt Wort halten.",
        "exampleTranslation": "A promise to yourself means keeping your word.",
        "quizOptions": [
          "To read aloud",
          "To ask a stranger",
          "To keep one's word"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "ESSENTIAL",
        "phrase": "Auf das Wesentliche",
        "pronunciation": "owf dahs VAY-zent-likh-eh",
        "englishMeaning": "On what truly matters",
        "exampleSentence": "Konzentriere dich auf das Wesentliche.",
        "exampleTranslation": "Concentrate on what truly matters.",
        "quizOptions": [
          "On what truly matters",
          "On the top shelf",
          "At the train station"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "RENEWAL",
        "phrase": "Ein frischer Anfang",
        "pronunciation": "ayne FRISH-er AHN-fahng",
        "englishMeaning": "A fresh start",
        "exampleSentence": "Jede Pause ermöglicht einen frischen Anfang.",
        "exampleTranslation": "Every pause allows a fresh start.",
        "quizOptions": [
          "A long holiday",
          "A fresh start",
          "A closed window"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "CONFIDENCE",
        "phrase": "Auf gutem Weg",
        "pronunciation": "owf GOO-tem VEHK",
        "englishMeaning": "On the right track",
        "exampleSentence": "Mit dieser Gewohnheit bist du auf gutem Weg.",
        "exampleTranslation": "With this habit you are on the right track.",
        "quizOptions": [
          "On the wrong bridge",
          "In the old city",
          "On the right track"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "EVERYDAY",
        "phrase": "Ganz genau",
        "pronunciation": "gahnts geh-NOW",
        "englishMeaning": "Exactly right",
        "exampleSentence": "Ganz genau, Fokus schlägt Hektik.",
        "exampleTranslation": "Exactly right, focus beats frantic hurry.",
        "quizOptions": [
          "Exactly right",
          "Almost empty",
          "Hardly possible"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "PATIENCE",
        "phrase": "Geduld bringt Rosen",
        "pronunciation": "geh-DOOLT brinkt ROH-zen",
        "englishMeaning": "Patience brings rewards",
        "exampleSentence": "Arbeite ruhig weiter — Geduld bringt Rosen.",
        "exampleTranslation": "Keep working calmly — patience brings rewards.",
        "quizOptions": [
          "Winter brings snow",
          "Patience brings rewards",
          "Haste breaks glass"
        ]
      },
      {
        "language": "GERMAN",
        "categoryTag": "ENERGY",
        "phrase": "Mit voller Kraft",
        "pronunciation": "mit FOH-ler KRAHFT",
        "englishMeaning": "With full strength",
        "exampleSentence": "Widme dich dieser Aufgabe mit voller Kraft.",
        "exampleTranslation": "Devote yourself to this task with full strength.",
        "quizOptions": [
          "With empty hands",
          "In quiet doubt",
          "With full strength"
        ]
      }
    ],
    "YORUBA": [
      {
        "language": "YORUBA",
        "categoryTag": "WISDOM & FOCUS",
        "phrase": "Ìgbésẹ̀ kọ̀ọ̀kan",
        "pronunciation": "ee-gbeh-SEH koh-oh-KAHN",
        "englishMeaning": "One step at a time",
        "exampleSentence": "Ìgbésẹ̀ kọ̀ọ̀kan ni a fi ń gun òkè.",
        "exampleTranslation": "One step at a time is how we climb a mountain.",
        "quizOptions": [
          "One step at a time",
          "Good morning friend",
          "Welcome back home"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "ENCOURAGEMENT",
        "phrase": "Má ṣe juwọ́ sílẹ̀",
        "pronunciation": "MAH sheh joo-WOH see-LEH",
        "englishMeaning": "Do not give up",
        "exampleSentence": "Má ṣe juwọ́ sílẹ̀ lórí èròǹgbà rẹ.",
        "exampleTranslation": "Do not give up on your goal.",
        "quizOptions": [
          "Come and eat now",
          "Do not give up",
          "Where are you going"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "INTENTIONALITY",
        "phrase": "Àkókò ṣeyebíye",
        "pronunciation": "ah-KOH-koh sheh-yeh-BEE-yeh",
        "englishMeaning": "Time is precious",
        "exampleSentence": "Àkókò ṣeyebíye, lo tirẹ̀ dáadáa.",
        "exampleTranslation": "Time is precious, use yours well.",
        "quizOptions": [
          "The weather is cool",
          "The market is full",
          "Time is precious"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "GREETING",
        "phrase": "Ẹ kú iṣẹ́",
        "pronunciation": "eh KOO ee-SHEH",
        "englishMeaning": "Well done at your work",
        "exampleSentence": "Ẹ kú iṣẹ́, Ọlọ́run á bùkún akitiyan yín.",
        "exampleTranslation": "Well done at work, may God bless your effort.",
        "quizOptions": [
          "Well done at your work",
          "Good night everyone",
          "Where is the road"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "GRATITUDE",
        "phrase": "Ẹ ṣé púpọ̀",
        "pronunciation": "eh SHEH POO-poh",
        "englishMeaning": "Thank you very much",
        "exampleSentence": "Ẹ ṣé púpọ̀ fún ìrànlọ́wọ́ yín lónìí.",
        "exampleTranslation": "Thank you very much for your help today.",
        "quizOptions": [
          "Please wait for me",
          "Thank you very much",
          "See you next week"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "PATIENCE",
        "phrase": "Sùúrù Baba Ìwà",
        "pronunciation": "soo-OO-roo bah-bah ee-WAH",
        "englishMeaning": "Patience is the father of character",
        "exampleSentence": "Fi sùúrù ṣe iṣẹ́ rẹ; sùúrù baba ìwà.",
        "exampleTranslation": "Do your work patiently; patience is the crown of character.",
        "quizOptions": [
          "Haste makes rich quickly",
          "Rain falls in the morning",
          "Patience is the father of character"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "DAILY FOCUS",
        "phrase": "Fọkàn sí i",
        "pronunciation": "foh-KAHN SEE ee",
        "englishMeaning": "Put your mind to it",
        "exampleSentence": "Fọkàn sí ohun tí ò ń kọ́ lọ́wọ́.",
        "exampleTranslation": "Put your mind to what you are studying right now.",
        "quizOptions": [
          "Put your mind to it",
          "Close the front door",
          "Put it on the table"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "PEACE",
        "phrase": "Àlàáfíà ọkàn",
        "pronunciation": "ah-lah-ah-FEE-ah oh-KAHN",
        "englishMeaning": "Peace of mind",
        "exampleSentence": "Ìdákẹ́jẹ́ẹ́ máa ń fúnni ní àlàáfíà ọkàn.",
        "exampleTranslation": "Quietness gives a person peace of mind.",
        "quizOptions": [
          "Plenty of noise",
          "Peace of mind",
          "Long journey ahead"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "PERSEVERANCE",
        "phrase": "Tẹ̀síwájú",
        "pronunciation": "teh-see-WAH-joo",
        "englishMeaning": "Press forward / Keep going",
        "exampleSentence": "Má bẹ̀rù ìṣòro, tẹ̀síwájú!",
        "exampleTranslation": "Do not fear difficulty, press forward!",
        "quizOptions": [
          "Sit down quietly",
          "Turn back quickly",
          "Press forward / Keep going"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "WISDOM",
        "phrase": "Ọgbọ́n ju agbára lọ",
        "pronunciation": "oh-GBOHN joo ah-GBAH-rah loh",
        "englishMeaning": "Wisdom is greater than strength",
        "exampleSentence": "Ronu jinlẹ̀ torí ọgbọ́n ju agbára lọ.",
        "exampleTranslation": "Think deeply because wisdom exceeds brute force.",
        "quizOptions": [
          "Wisdom is greater than strength",
          "Money buys everything",
          "Speed beats care"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "MORNING",
        "phrase": "Ẹ káàárọ̀",
        "pronunciation": "eh kah-AH-roh",
        "englishMeaning": "Good morning",
        "exampleSentence": "Ẹ káàárọ̀, báwo ni oorun yín?",
        "exampleTranslation": "Good morning, how was your sleep?",
        "quizOptions": [
          "Good evening",
          "Good morning",
          "Safe journey"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "AFTERNOON",
        "phrase": "Ẹ káàsán",
        "pronunciation": "eh kah-ah-SAHN",
        "englishMeaning": "Good afternoon",
        "exampleSentence": "Ẹ káàsán, ṣé iṣẹ́ ń lọ déédéé?",
        "exampleTranslation": "Good afternoon, is work going smoothly?",
        "quizOptions": [
          "Happy celebration",
          "Welcome traveller",
          "Good afternoon"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "DILIGENCE",
        "phrase": "Iṣẹ́ lòògùn ìṣẹ́",
        "pronunciation": "ee-SHEH loh-oh-GOON ee-SHEH",
        "englishMeaning": "Hard work is the cure for poverty",
        "exampleSentence": "Múra sí iṣẹ́ rẹ; iṣẹ́ lòògùn ìṣẹ́.",
        "exampleTranslation": "Be diligent at your work; diligence cures lack.",
        "quizOptions": [
          "Hard work is the cure for poverty",
          "Sleep all afternoon",
          "Words build a house"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "CLARITY",
        "phrase": "Ó yé mi dáadáa",
        "pronunciation": "oh YAY mee DAH-dah",
        "englishMeaning": "I understand clearly",
        "exampleSentence": "Àlàyé rẹ yé mi dáadáa.",
        "exampleTranslation": "Your explanation is very clear to me.",
        "quizOptions": [
          "I forgot the book",
          "I understand clearly",
          "It is very far away"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "ACTION",
        "phrase": "Jẹ́ ká bẹ̀rẹ̀",
        "pronunciation": "jeh KAH beh-REH",
        "englishMeaning": "Let us begin",
        "exampleSentence": "Ohun gbogbo ti ṣetán, jẹ́ ká bẹ̀rẹ̀.",
        "exampleTranslation": "Everything is ready, let us begin.",
        "quizOptions": [
          "Let us go to sleep",
          "Let us ask tomorrow",
          "Let us begin"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "STEADINESS",
        "phrase": "Diẹ̀diẹ̀ nimú ẹlẹ́dẹ̀ẹ́ fi ń wọgbà",
        "pronunciation": "dee-eh-DEE-eh nee-MOO eh-leh-DEH fihn woh-GBAH",
        "englishMeaning": "Little by little steady effort succeeds",
        "exampleSentence": "Má yára ju; diẹ̀diẹ̀ ni iṣẹ́ ńlá fi ń parí.",
        "exampleTranslation": "Don't rush frantically; big work finishes little by little.",
        "quizOptions": [
          "Little by little steady effort succeeds",
          "Loud thunder brings rain",
          "Night comes very fast"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "ENCOURAGEMENT",
        "phrase": "O kú àkitiyan",
        "pronunciation": "oh KOO ah-kee-tee-YAHN",
        "englishMeaning": "Well done for your effort",
        "exampleSentence": "O kú àkitiyan lórí ìkẹ́kọ̀ọ́ rẹ!",
        "exampleTranslation": "Well done for your effort on your studies!",
        "quizOptions": [
          "Happy birthday to you",
          "Well done for your effort",
          "Please bring some water"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "HOPE",
        "phrase": "Ìrètí wà",
        "pronunciation": "ee-reh-TEE WAH",
        "englishMeaning": "There is hope",
        "exampleSentence": "Má banújẹ́, ìrètí wà fún ọ̀la.",
        "exampleTranslation": "Do not be discouraged, there is hope for tomorrow.",
        "quizOptions": [
          "There is no time",
          "The road is closed",
          "There is hope"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "TRUTH",
        "phrase": "Òótọ́ ni",
        "pronunciation": "oh-oh-TOH nee",
        "englishMeaning": "That is true",
        "exampleSentence": "Òótọ́ ni pé ìfarabalẹ̀ mú èrè wá.",
        "exampleTranslation": "It is true that calm focus brings reward.",
        "quizOptions": [
          "That is true",
          "That is a joke",
          "Who said that"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "CONVERSATION",
        "phrase": "Báwo ni nǹkan?",
        "pronunciation": "BAH-woh nee N-kahn",
        "englishMeaning": "How are things?",
        "exampleSentence": "Báwo ni nǹkan níbi iṣẹ́ lónìí?",
        "exampleTranslation": "How are things at work today?",
        "quizOptions": [
          "What is your name?",
          "How are things?",
          "How old are you?"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "RESPONSE",
        "phrase": "Àlàáfíà ni",
        "pronunciation": "ah-lah-ah-FEE-ah nee",
        "englishMeaning": "All is well / In peace",
        "exampleSentence": "Adúpẹ́, àlàáfíà ni gbogbo rẹ̀.",
        "exampleTranslation": "We give thanks, everything is well.",
        "quizOptions": [
          "It is raining heavily",
          "Nobody is around",
          "All is well / In peace"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "PURPOSE",
        "phrase": "Pẹ̀lú èròǹgbà",
        "pronunciation": "peh-LOO eh-roh-N-gbah",
        "englishMeaning": "With clear purpose",
        "exampleSentence": "Ṣe gbogbo nǹkan lónìí pẹ̀lú èròǹgbà.",
        "exampleTranslation": "Do everything today with clear purpose.",
        "quizOptions": [
          "With clear purpose",
          "Without any plan",
          "In great anger"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "DISCIPLINE",
        "phrase": "Ìkóra-ẹni-níjàánu",
        "pronunciation": "ee-KOH-rah-eh-nee-nee-JAH-noo",
        "englishMeaning": "Self-control / Discipline",
        "exampleSentence": "Ìkóra-ẹni-níjàánu ló ń dáàbò bo àṣeyọrí.",
        "exampleTranslation": "Self-discipline protects lasting success.",
        "quizOptions": [
          "Careless celebration",
          "Self-control / Discipline",
          "Sudden surprise"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "JOY",
        "phrase": "Inú mi dùn",
        "pronunciation": "ee-NOO mee DOON",
        "englishMeaning": "I am glad / happy",
        "exampleSentence": "Inú mi dùn pé mo parí iṣẹ́ náà.",
        "exampleTranslation": "I am glad that I finished the task.",
        "quizOptions": [
          "I am feeling sleepy",
          "I lost my pen",
          "I am glad / happy"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "BLESSING",
        "phrase": "Á dára fún ọ",
        "pronunciation": "ah DAH-rah foon OH",
        "englishMeaning": "It will go well with you",
        "exampleSentence": "Máa ṣe rere, á dára fún ọ.",
        "exampleTranslation": "Keep doing good, it will go well with you.",
        "quizOptions": [
          "It will go well with you",
          "Wait by the gate",
          "Call me tonight"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "READINESS",
        "phrase": "Mo ti ṣetán",
        "pronunciation": "moh tee sheh-TAHN",
        "englishMeaning": "I am ready",
        "exampleSentence": "Mo ti ṣetán láti kọ́ ohun tuntun.",
        "exampleTranslation": "I am ready to learn something new.",
        "quizOptions": [
          "I have already left",
          "I am ready",
          "I am still eating"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "QUIETNESS",
        "phrase": "Fara balẹ̀",
        "pronunciation": "fah-rah bah-LEH",
        "englishMeaning": "Be calm and composed",
        "exampleSentence": "Fara balẹ̀ kí o lè ronú jinlẹ̀.",
        "exampleTranslation": "Be calm and composed so you can think deeply.",
        "quizOptions": [
          "Run down the street",
          "Shout very loudly",
          "Be calm and composed"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "GRATITUDE",
        "phrase": "Mo dúpẹ́ lọ́wọ́ Ọlọ́run",
        "pronunciation": "moh doo-PEH loh-WOH oh-LOH-roon",
        "englishMeaning": "I thank God",
        "exampleSentence": "Mo dúpẹ́ lọ́wọ́ Ọlọ́run fún ọjọ́ tuntun yìí.",
        "exampleTranslation": "I thank God for this brand-new day.",
        "quizOptions": [
          "I thank God",
          "I am going to market",
          "I need a new chair"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "EXCELLENCE",
        "phrase": "Ṣe é dáadáa",
        "pronunciation": "sheh AY DAH-dah",
        "englishMeaning": "Do it excellently",
        "exampleSentence": "Ohunkóhun tí o bá dáwọ́ lé, ṣe é dáadáa.",
        "exampleTranslation": "Whatever you set your hand to, do it excellently.",
        "quizOptions": [
          "Leave it unfinished",
          "Do it excellently",
          "Hide it away"
        ]
      },
      {
        "language": "YORUBA",
        "categoryTag": "FAREWELL",
        "phrase": "Ó dàbọ̀ ná",
        "pronunciation": "oh DAH-boh NAH",
        "englishMeaning": "Bye for now",
        "exampleSentence": "Mo ń padà sí iṣẹ́ mi, ó dàbọ̀ ná!",
        "exampleTranslation": "I am returning to my work, bye for now!",
        "quizOptions": [
          "Come inside quickly",
          "Who is knocking",
          "Bye for now"
        ]
      }
    ],
    "ITALIAN": [
      {
        "language": "ITALIAN",
        "categoryTag": "DAILY FOCUS",
        "phrase": "Un passo alla volta",
        "pronunciation": "oon PAH-soh AH-lah VOHL-tah",
        "englishMeaning": "One step at a time",
        "exampleSentence": "Facciamo tutto un passo alla volta.",
        "exampleTranslation": "Let's do everything one step at a time.",
        "quizOptions": [
          "One step at a time",
          "Once upon a time",
          "See you tonight"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "ENCOURAGEMENT",
        "phrase": "Ne vale la pena",
        "pronunciation": "neh VAH-leh lah PEH-nah",
        "englishMeaning": "It is well worth it",
        "exampleSentence": "Studiare con calma ne vale la pena.",
        "exampleTranslation": "Studying calmly is well worth it.",
        "quizOptions": [
          "Excuse me please",
          "It is well worth it",
          "Where is the station"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "PERSEVERANCE",
        "phrase": "Non mollare mai",
        "pronunciation": "nohn mohl-LAH-reh MY",
        "englishMeaning": "Never give up",
        "exampleSentence": "Sei vicino al traguardo, non mollare mai!",
        "exampleTranslation": "You are close to the finish line, never give up!",
        "quizOptions": [
          "Never drive fast",
          "Do not forget the ticket",
          "Never give up"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "ACTION",
        "phrase": "Mettiamoci al lavoro",
        "pronunciation": "met-TYAH-moh-chee ahl lah-VOH-roh",
        "englishMeaning": "Let's get to work",
        "exampleSentence": "Il piano è chiaro, mettiamoci al lavoro.",
        "exampleTranslation": "The plan is clear, let's get to work.",
        "quizOptions": [
          "Let's get to work",
          "Let's take a vacation",
          "Let's close the doors"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "CALM",
        "phrase": "Con calma",
        "pronunciation": "kohn KAHL-mah",
        "englishMeaning": "Calmly / Without rushing",
        "exampleSentence": "Respira profondamente e procedi con calma.",
        "exampleTranslation": "Breathe deeply and proceed calmly.",
        "quizOptions": [
          "With loud music",
          "Calmly / Without rushing",
          "In great danger"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "EVERYDAY",
        "phrase": "Piano piano",
        "pronunciation": "PYAH-noh PYAH-noh",
        "englishMeaning": "Slowly and steadily",
        "exampleSentence": "Chi va piano va sano e va lontano.",
        "exampleTranslation": "Who goes steadily goes safely and goes far.",
        "quizOptions": [
          "Loud and clear",
          "Sooner or later",
          "Slowly and steadily"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "GRATITUDE",
        "phrase": "Ti ringrazio molto",
        "pronunciation": "tee reen-GRAHT-syoh MOHL-toh",
        "englishMeaning": "Thank you very much",
        "exampleSentence": "Ti ringrazio molto per il tuo consiglio.",
        "exampleTranslation": "Thank you very much for your advice.",
        "quizOptions": [
          "Thank you very much",
          "I am waiting outside",
          "I lost my umbrella"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "CLARITY",
        "phrase": "Senza alcun dubbio",
        "pronunciation": "SEN-tsah ahl-KOON DOOB-byoh",
        "englishMeaning": "Without any doubt",
        "exampleSentence": "Questa è senza alcun dubbio la scelta giusta.",
        "exampleTranslation": "This is without any doubt the right choice.",
        "quizOptions": [
          "Without any salt",
          "Without any doubt",
          "Under the bridge"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "TIME",
        "phrase": "In tempo",
        "pronunciation": "een TEM-poh",
        "englishMeaning": "On time",
        "exampleSentence": "Senza distrazioni finisco sempre in tempo.",
        "exampleTranslation": "Without distractions I always finish on time.",
        "quizOptions": [
          "Out of season",
          "In winter",
          "On time"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "CONVERSATION",
        "phrase": "Come procede?",
        "pronunciation": "KOH-meh proh-CHEH-deh",
        "englishMeaning": "How is it progressing?",
        "exampleSentence": "Ciao! Come procede il tuo progetto oggi?",
        "exampleTranslation": "Hi! How is your project progressing today?",
        "quizOptions": [
          "How is it progressing?",
          "How much is the coffee?",
          "Where is the hotel?"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "POLITENESS",
        "phrase": "Con vero piacere",
        "pronunciation": "kohn VEH-roh pyah-CHEH-reh",
        "englishMeaning": "With true pleasure",
        "exampleSentence": "Con vero piacere ti do una mano.",
        "exampleTranslation": "With true pleasure I'll lend you a hand.",
        "quizOptions": [
          "With great regret",
          "With true pleasure",
          "Early in the week"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "INTENTIONALITY",
        "phrase": "Cogliere l'attimo",
        "pronunciation": "KOH-lyeh-reh LAHT-tee-moh",
        "englishMeaning": "Seize the moment",
        "exampleSentence": "Dobbiamo cogliere l'attimo con saggezza.",
        "exampleTranslation": "We must seize the moment wisely.",
        "quizOptions": [
          "Miss the train",
          "Count the coins",
          "Seize the moment"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "DECISION",
        "phrase": "Dipende da te",
        "pronunciation": "dee-PEN-deh dah TEH",
        "englishMeaning": "It depends on you",
        "exampleSentence": "Il risultato di oggi dipende da te.",
        "exampleTranslation": "Today's result depends on you.",
        "quizOptions": [
          "It depends on you",
          "It belongs to her",
          "It starts at noon"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "CLARITY",
        "phrase": "Ha perfettamente senso",
        "pronunciation": "ah per-fet-tah-MEN-teh SEN-soh",
        "englishMeaning": "It makes perfect sense",
        "exampleSentence": "La tua strategia ha perfettamente senso.",
        "exampleTranslation": "Your strategy makes perfect sense.",
        "quizOptions": [
          "It makes too much noise",
          "It makes perfect sense",
          "It costs too much"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "ACTION",
        "phrase": "Subito adesso",
        "pronunciation": "SOO-bee-toh ah-DES-soh",
        "englishMeaning": "Right now / Immediately",
        "exampleSentence": "Inizio il capitolo più importante subito adesso.",
        "exampleTranslation": "I'm starting the top chapter right now.",
        "quizOptions": [
          "Next autumn",
          "Two days ago",
          "Right now / Immediately"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "EVERYDAY",
        "phrase": "Di tanto in tanto",
        "pronunciation": "dee TAHN-toh een TAHN-toh",
        "englishMeaning": "Every now and then",
        "exampleSentence": "Faccio una pausa silenziosa di tanto in tanto.",
        "exampleTranslation": "I take a quiet pause every now and then.",
        "quizOptions": [
          "Every now and then",
          "From top to bottom",
          "All day Sunday"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "ENCOURAGEMENT",
        "phrase": "Continua così!",
        "pronunciation": "kohn-TEE-nwah koh-SEE",
        "englishMeaning": "Keep going like this!",
        "exampleSentence": "Ottimo lavoro finora — continua così!",
        "exampleTranslation": "Great work so far — keep going like this!",
        "quizOptions": [
          "Wait right there!",
          "Keep going like this!",
          "Turn off the light!"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "COURTESY",
        "phrase": "Buona giornata",
        "pronunciation": "BWOH-nah jor-NAH-tah",
        "englishMeaning": "Have a lovely day",
        "exampleSentence": "Grazie di tutto e buona giornata!",
        "exampleTranslation": "Thanks for everything and have a lovely day!",
        "quizOptions": [
          "Good night friend",
          "Happy anniversary",
          "Have a lovely day"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "MINDSET",
        "phrase": "Mente lucida",
        "pronunciation": "MEN-teh LOO-chee-dah",
        "englishMeaning": "A clear mind",
        "exampleSentence": "Il silenzio restituisce una mente lucida.",
        "exampleTranslation": "Silence restores a clear mind.",
        "quizOptions": [
          "A clear mind",
          "A heavy suitcase",
          "A closed door"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "WISDOM",
        "phrase": "Ogni minuto conta",
        "pronunciation": "OH-nyee mee-NOO-toh KOHN-tah",
        "englishMeaning": "Every minute counts",
        "exampleSentence": "Quando lavori a ciò che ami, ogni minuto conta.",
        "exampleTranslation": "When working on what you love, every minute counts.",
        "quizOptions": [
          "Every shop is open",
          "Every minute counts",
          "Every street is long"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "CONVERSATION",
        "phrase": "Nessun problema",
        "pronunciation": "nes-SOON proh-BLEH-mah",
        "englishMeaning": "No problem at all",
        "exampleSentence": "Nessun problema, riprendiamo da qui.",
        "exampleTranslation": "No problem at all, let's resume from here.",
        "quizOptions": [
          "No ticket left",
          "No answer yet",
          "No problem at all"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "RENEWAL",
        "phrase": "Un nuovo inizio",
        "pronunciation": "oon NWOH-voh ee-NEET-syoh",
        "englishMeaning": "A fresh beginning",
        "exampleSentence": "Ogni mattina porta un nuovo inizio.",
        "exampleTranslation": "Every morning brings a fresh beginning.",
        "quizOptions": [
          "A fresh beginning",
          "A final chapter",
          "An old memory"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "COMMITMENT",
        "phrase": "Mantenere la parola",
        "pronunciation": "mahn-teh-NEH-reh lah pah-ROH-lah",
        "englishMeaning": "To keep one's word",
        "exampleSentence": "Finire il compito significa mantenere la parola.",
        "exampleTranslation": "Finishing the task means keeping one's word.",
        "quizOptions": [
          "To sing a song",
          "To keep one's word",
          "To buy a newspaper"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "FOCUS",
        "phrase": "Una cosa per volta",
        "pronunciation": "OO-nah KOH-zah per VOHL-tah",
        "englishMeaning": "One thing at a time",
        "exampleSentence": "Fai bene una cosa per volta.",
        "exampleTranslation": "Do one thing well at a time.",
        "quizOptions": [
          "Everything together",
          "Nothing at all",
          "One thing at a time"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "CONFIDENCE",
        "phrase": "Siamo sulla buona strada",
        "pronunciation": "SYAH-moh SOOL-lah BWOH-nah STRAH-dah",
        "englishMeaning": "We are on the right track",
        "exampleSentence": "Con questa costanza siamo sulla buona strada.",
        "exampleTranslation": "With this consistency we are on the right track.",
        "quizOptions": [
          "We are on the right track",
          "We are at the airport",
          "We missed the bus"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "REFLECTION",
        "phrase": "Mi rendo conto",
        "pronunciation": "mee REN-doh KOHN-toh",
        "englishMeaning": "I realize",
        "exampleSentence": "Ora mi rendo conto di quanto tempo ho risparmiato.",
        "exampleTranslation": "Now I realize how much time I saved.",
        "quizOptions": [
          "I am paying the bill",
          "I realize",
          "I forgot the address"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "ESSENTIAL",
        "phrase": "Dritto al punto",
        "pronunciation": "DREET-toh ahl POON-toh",
        "englishMeaning": "Straight to the point",
        "exampleSentence": "Andiamo dritto al punto essenziale.",
        "exampleTranslation": "Let's go straight to the essential point.",
        "quizOptions": [
          "Around the corner",
          "Across the river",
          "Straight to the point"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "COURAGE",
        "phrase": "Forza e coraggio",
        "pronunciation": "FOR-tsah eh koh-RAHD-joh",
        "englishMeaning": "Strength and courage",
        "exampleSentence": "Forza e coraggio, manca davvero poco!",
        "exampleTranslation": "Strength and courage, there's very little left!",
        "quizOptions": [
          "Strength and courage",
          "Bread and cheese",
          "Rain and wind"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "EVERYDAY",
        "phrase": "Certamente",
        "pronunciation": "cher-tah-MEN-teh",
        "englishMeaning": "Certainly / Of course",
        "exampleSentence": "Certamente, la qualità viene prima di tutto.",
        "exampleTranslation": "Certainly, quality comes first of all.",
        "quizOptions": [
          "Rarely ever",
          "Certainly / Of course",
          "Impossible today"
        ]
      },
      {
        "language": "ITALIAN",
        "categoryTag": "FAREWELL",
        "phrase": "A più tardi",
        "pronunciation": "ah pyoo TAR-dee",
        "englishMeaning": "See you later",
        "exampleSentence": "Torno allo studio adesso, a più tardi!",
        "exampleTranslation": "I'm heading back to studying now, see you later!",
        "quizOptions": [
          "Until last week",
          "Good morning sir",
          "See you later"
        ]
      }
    ]
  },
  "bookInsights": [
    {
      "categoryTag": "DEEP WORK",
      "title": "Attention Residue Costs More Than 30 Seconds",
      "sourceInspiration": "Cal Newport • Deep Work",
      "insightBody": "A “quick 30-second check” of a social feed leaves attention residue in working memory for up to 15 minutes afterward. Protecting uninterrupted blocks is what makes complex work feel effortless instead of exhausting.",
      "oneMinuteAction": "Pick one single task and stay with it for the next 15 minutes before switching apps."
    },
    {
      "categoryTag": "HABIT ARCHITECTURE",
      "title": "Urges Peak and Pass Within 90 Seconds",
      "sourceInspiration": "Behavioral Neuroscience",
      "insightBody": "Most phone-checking is triggered by a micro-moment of friction—a hard sentence, waiting for a file to load, or mild fatigue. When you don't feed that urge immediately, it fades within 60 to 90 seconds.",
      "oneMinuteAction": "Notice what triggered reaching for your phone right now, take one slow breath, and return to what was in front of you."
    },
    {
      "categoryTag": "IDENTITY HABITS",
      "title": "Votes for the Person You Are Becoming",
      "sourceInspiration": "James Clear • Atomic Habits",
      "insightBody": "Every time you intercept an automatic scroll and choose an intentional action instead, you cast a concrete vote for being a focused, purposeful person. Small wins compound faster than dramatic resolutions.",
      "oneMinuteAction": "Complete the smallest two-minute piece of your most important priority right now."
    },
    {
      "categoryTag": "REST & CLARITY",
      "title": "Real Rest Is Quiet, Not High-Stimulation",
      "sourceInspiration": "Cal Newport • Digital Minimalism",
      "insightBody": "Rapid-fire short videos feel like a break, yet force your brain to process dozens of emotional context switches per minute. Genuine mental recovery comes from low-stimulation pauses: stretching, prayer, water, or looking out a window.",
      "oneMinuteAction": "Look away from all screens at something 20 feet away for 20 seconds and relax your shoulders."
    },
    {
      "categoryTag": "ESSENTIALISM",
      "title": "Trade Popularity of Inputs for Quality of Output",
      "sourceInspiration": "Creative Stewardship",
      "insightBody": "Consuming what everyone else is watching makes you think like everyone else. Guarding quiet hours for reading, reflection, and creation builds depth that noisy feeds can never replicate.",
      "oneMinuteAction": "Read two pages of a book you care about—or jot down one original thought."
    },
    {
      "categoryTag": "SYSTEMS OVER GOALS",
      "title": "Environment Beats Willpower Every Afternoon",
      "sourceInspiration": "James Clear • Atomic Habits",
      "insightBody": "Disciplined people rarely use more willpower than anyone else—they simply design environments with fewer temptations. Having a schedule guard your focus saves willpower for the work itself.",
      "oneMinuteAction": "Place your phone face-down out of arm's reach for your next 25-minute work sprint."
    },
    {
      "categoryTag": "STOIC CLARITY",
      "title": "Ask at Every Moment: Is This Necessary?",
      "sourceInspiration": "Marcus Aurelius • Meditations",
      "insightBody": "Most mental fatigue comes not from our essential responsibilities, but from dozens of unnecessary reactions, comparisons, and tabs we carry alongside them. Eliminating the unnecessary instantly restores energy.",
      "oneMinuteAction": "Close two unnecessary browser tabs or background tasks right now."
    },
    {
      "categoryTag": "SINGLE-TASKING",
      "title": "To Be Everywhere Is to Be Nowhere",
      "sourceInspiration": "Seneca • Letters from a Stoic",
      "insightBody": "Splitting attention across messages, feeds, and work creates the illusion of speed while halving comprehension. Giving 100% presence to one thing at a time finishes work faster and calmer.",
      "oneMinuteAction": "Write down the single outcome that would make the next 30 minutes a clear win."
    },
    {
      "categoryTag": "INTERNAL TRIGGERS",
      "title": "Distraction Begins Inside, Not on the Screen",
      "sourceInspiration": "Nir Eyal • Indistractable",
      "insightBody": "Notifications are only external triggers; the deeper driver of distraction is seeking escape from boredom, uncertainty, or stress. Naming the feeling gently disarms its power to pull you off course.",
      "oneMinuteAction": "Label what you felt ten seconds ago—bored, stuck, or tired—and choose a real fix (water, stretch, or clarifying the next step)."
    },
    {
      "categoryTag": "THE ONE THING",
      "title": "Lead Dominoes Make Everything Else Easier",
      "sourceInspiration": "Gary Keller • The ONE Thing",
      "insightBody": "Not all tasks on a to-do list carry equal weight. Knocking over the single lead domino first makes the rest of your day feel lighter, whereas busywork leaves the heaviest task hanging over you.",
      "oneMinuteAction": "Ask: 'What is the one thing I can do next such that doing it makes everything else easier?' Start there."
    },
    {
      "categoryTag": "FLOW STATE",
      "title": "The First 10 Minutes Are Just Warm-Up Friction",
      "sourceInspiration": "Mihaly Csikszentmihalyi • Flow",
      "insightBody": "Deep engagement almost never feels effortless in minute one; the brain resists shifting gears for the first 8 to 10 minutes. Once you push gently past that warm-up barrier, flow takes over.",
      "oneMinuteAction": "Commit to working on your task for just 10 uninterrupted minutes before re-evaluating."
    },
    {
      "categoryTag": "TIME STEWARDSHIP",
      "title": "We Guard Our Money Yet Give Away Our Hours",
      "sourceInspiration": "Seneca • On the Shortness of Life",
      "insightBody": "Nobody hands their wallet to strangers on the street, yet algorithms happily take hours of our irreplaceable attention for free. Treating your hours like sacred capital changes every choice.",
      "oneMinuteAction": "Reclaim the next 20 minutes as high-value time reserved strictly for your own goals."
    },
    {
      "categoryTag": "GETTING THINGS DONE",
      "title": "Your Mind Is for Having Ideas, Not Holding Them",
      "sourceInspiration": "David Allen • Getting Things Done",
      "insightBody": "Unwritten reminders and half-formed worries loop in working memory and make concentrating hard. Capturing open loops onto paper or a trusted note frees your brain to focus completely.",
      "oneMinuteAction": "Switch to Quick Note and dump any nagging reminder out of your head in one sentence."
    },
    {
      "categoryTag": "CREATIVE COURAGE",
      "title": "Resistance Points Directly at Meaningful Work",
      "sourceInspiration": "Steven Pressfield • The War of Art",
      "insightBody": "The stronger the urge to check social media right before starting a project, the more that project likely matters to your growth. Resistance never bothers attacking trivial work.",
      "oneMinuteAction": "Smile at the resistance and write the very first rough sentence or line of that project now."
    },
    {
      "categoryTag": "ESSENTIAL PRIORITIES",
      "title": "If You Don't Prioritize Your Time, Someone Else Will",
      "sourceInspiration": "Greg McKeown • Essentialism",
      "insightBody": "Every app on your phone employs teams of engineers optimizing to capture your spare minutes. Having a pre-decided schedule keeps you—not an algorithm—the author of your day.",
      "oneMinuteAction": "Review what you planned for this afternoon and say a firm 'not right now' to everything else."
    },
    {
      "categoryTag": "CLEAR THINKING",
      "title": "Ordinary Moments Determine Extraordinary Outcomes",
      "sourceInspiration": "Shane Parrish • Clear Thinking",
      "insightBody": "Bigturning points rarely look dramatic in real time; they are built out of hundreds of ordinary 2:00 PM choices when you're slightly tired. Winning the small pause wins the month.",
      "oneMinuteAction": "Take a sip of water, sit upright, and win just this next half-hour block."
    },
    {
      "categoryTag": "FINITE TIME",
      "title": "Joyful Focus Requires Letting Go of FOMO",
      "sourceInspiration": "Oliver Burkeman • Four Thousand Weeks",
      "insightBody": "Trying to keep up with every message, trend, and headline guarantees missing out on the one life actually happening in front of you. Choosing one thing wholeheartedly means gladly missing out on ninety-nine distractions.",
      "oneMinuteAction": "Give yourself full permission to ignore trending feeds for the rest of this focus window."
    },
    {
      "categoryTag": "SPACE TO CHOOSE",
      "title": "Between Stimulus and Response Lies Your Freedom",
      "sourceInspiration": "Viktor Frankl • Man's Search for Meaning",
      "insightBody": "Habitual phone-checking shrinks the gap between an urge and a tap down to zero milliseconds. Inserting a five-second pause reopens the space where conscious choice and freedom live.",
      "oneMinuteAction": "Use this pause to consciously choose your next action rather than running on autopilot."
    },
    {
      "categoryTag": "COMPOUNDING MASTERY",
      "title": "One Percent Better Today Multiplies Quietly",
      "sourceInspiration": "Compound Growth Principle",
      "insightBody": "Thirty extra minutes of focused reading, coding, prayer, or skill practice a day adds up to over 180 focused hours a year—equivalent to four and a half full workweeks of pure progress.",
      "oneMinuteAction": "Invest the next 15 minutes directly into a skill or project that compounds over years."
    },
    {
      "categoryTag": "NEXT PHYSICAL ACTION",
      "title": "Vague Tasks Breed Procrastination",
      "sourceInspiration": "Execution Psychology",
      "insightBody": "We rarely procrastinate on clear, tiny actions; we procrastinate on blurry labels like 'Work on report' or 'Study.' Shrinking the task down to a concrete physical verb unlocks immediate motion.",
      "oneMinuteAction": "Rename your current task as one concrete physical step—like 'Outline 3 bullet points'—and do it."
    },
    {
      "categoryTag": "BOREDOM TOLERANCE",
      "title": "Quiet Boredom Unlocks Your Best Original Ideas",
      "sourceInspiration": "Default Mode Network Research",
      "insightBody": "Neuroscience shows that your brain's creative problem-solving network activates during quiet, unstimulated moments—walking, showering, or waiting in line. Filling every gap with feeds starves insight.",
      "oneMinuteAction": "Stand up and walk for 60 seconds without audio or screens, letting your mind wander freely."
    },
    {
      "categoryTag": "CRAFTSMANSHIP",
      "title": "Professionals Don't Wait to Feel Inspired",
      "sourceInspiration": "Cal Newport • So Good They Can't Ignore You",
      "insightBody": "Amateurs wait for a burst of motivation before focusing; craftsmen keep steady appointments with their work and watch inspiration show up five minutes after starting.",
      "oneMinuteAction": "Start your timer for 20 minutes and begin regardless of mood—momentum will follow."
    },
    {
      "categoryTag": "ENERGY MANAGEMENT",
      "title": "Match High-Focus Work to High-Clarity Hours",
      "sourceInspiration": "Chronobiology & Ultradian Rhythms",
      "insightBody": "Human focus naturally moves in 90-minute waves followed by a 15-minute dip. Giving your sharpest morning or early-afternoon wave to social feeds trades prime creative fuel for pennies.",
      "oneMinuteAction": "If your mind is sharp right now, guard it for your hardest thinking task—save admin email for later."
    },
    {
      "categoryTag": "HABIT LOOPS",
      "title": "Keep the Cue, Upgrade the Rewarding Routine",
      "sourceInspiration": "Charles Duhigg • The Power of Habit",
      "insightBody": "Habits rarely disappear by sheer suppression; they stick when you keep the same cue (needing a brief mental breather) and swap in a genuinely refreshing routine.",
      "oneMinuteAction": "Take three slow breaths and drink half a glass of water before returning to your desk."
    },
    {
      "categoryTag": "DAILY ARCHITECTURE",
      "title": "How We Spend Our Days Is How We Spend Our Lives",
      "sourceInspiration": "Annie Dillard • The Writing Life",
      "insightBody": "A meaningful life isn't built in some distant future season when things finally slow down—it is built out of what we give our attention to during this exact hour.",
      "oneMinuteAction": "Ask yourself: 'What will I be proud to have finished by dinner tonight?' Move it forward now."
    },
    {
      "categoryTag": "COGNITIVE LOAD",
      "title": "Visual Clutter Competes With Working Memory",
      "sourceInspiration": "Princeton Neuroscience Institute",
      "insightBody": "Multiple open windows, unread badges, and cluttered desks silently tax your visual cortex and drain focus faster. Clearing your immediate workspace instantly calms mental noise.",
      "oneMinuteAction": "Clear your desk or screen down to the single document or tool you actually need right now."
    },
    {
      "categoryTag": "DECISION FATIGUE",
      "title": "Pre-Made Rules Save Hundreds of Micro-Debates",
      "sourceInspiration": "Roy Baumeister • Willpower Science",
      "insightBody": "Debating 'Should I check Instagram just for a minute?' twenty times a day exhausts your prefrontal cortex. A locked focus schedule eliminates the debate altogether so your energy stays intact.",
      "oneMinuteAction": "Thank your past self for setting this schedule, close the phone, and dive back in."
    },
    {
      "categoryTag": "STRATEGIC PATIENCE",
      "title": "The Dip Rewards Those Who Stay Focused",
      "sourceInspiration": "Seth Godin • The Dip",
      "insightBody": "Every worthwhile skill or project hits a middle stretch where novelty wears off and mastery hasn't arrived yet. Staying focused in that dip is where rare value is earned.",
      "oneMinuteAction": "Push one small step further through the tricky part of your current project."
    },
    {
      "categoryTag": "DEEP READING",
      "title": "Long-Form Reading Rebuilds Sustained Attention",
      "sourceInspiration": "Maryanne Wolf • Reader, Come Home",
      "insightBody": "Skimming rapid social posts trains the eye to dart and skip; reading even ten minutes of sustained prose rewires patience, empathy, and analytical depth.",
      "oneMinuteAction": "Read one uninterrupted page or passage slowly, absorbing every sentence."
    },
    {
      "categoryTag": "FIRST PRINCIPLES",
      "title": "Busyness Is Often Laziness in Disguise",
      "sourceInspiration": "Tim Ferriss • Effective Execution",
      "insightBody": "Checking messages and tidying minor details feels productive while avoiding the one high-leverage task that actually moves the needle. True productivity measures impact, not motion.",
      "oneMinuteAction": "Stop minor tinkering and spend the next 15 minutes on your highest-impact deliverable."
    },
    {
      "categoryTag": "MINDFUL PRESENCE",
      "title": "Undivided Attention Is Today's Rarest Gift",
      "sourceInspiration": "Relational Intentionality",
      "insightBody": "In a world where everyone half-listens while glancing at a screen, looking someone in the eye with your phone put away communicates deeper respect than a hundred likes.",
      "oneMinuteAction": "If you're with family, friends, or colleagues right now, pocket your phone and be 100% present."
    },
    {
      "categoryTag": "REFLECTIVE PROGRESS",
      "title": "Pain Plus Reflection Equals Progress",
      "sourceInspiration": "Ray Dalio • Principles",
      "insightBody": "Every distraction urge carries useful diagnostic data: Are you sleep-deprived, unclear on priorities, or avoiding a hard conversation? Spotting the root cause upgrades your system permanently.",
      "oneMinuteAction": "Identify one friction point in your workflow today and simplify it in 60 seconds."
    },
    {
      "categoryTag": "MOMENTUM PHYSICS",
      "title": "Objects in Focused Motion Stay in Motion",
      "sourceInspiration": "The Five-Minute Rule",
      "insightBody": "Starting from a dead stop takes ten times the energy of continuing once moving. Lower the bar to five honest minutes of effort—90% of the time you'll gladly keep going.",
      "oneMinuteAction": "Tell yourself 'just five focused minutes' and start immediately."
    },
    {
      "categoryTag": "SLEEP & COGNITION",
      "title": "Evening Screen Calm Protects Tomorrow's Willpower",
      "sourceInspiration": "Matthew Walker • Sleep Science",
      "insightBody": "Late-night bright feeds suppress melatonin and fragment REM sleep, leaving your prefrontal cortex far more impulsive the next morning. Winding down peacefully tonight protects tomorrow's focus.",
      "oneMinuteAction": "Plan a calm, screen-light wind-down ritual for the final 30 minutes before bed tonight."
    },
    {
      "categoryTag": "DOPAMINE BASELINE",
      "title": "Lower Artificial Spikes Make Real Work Satisfying",
      "sourceInspiration": "Anna Lembke • Dopamine Balance",
      "insightBody": "Flooding your brain with ultra-fast novelty makes normal reading, studying, and conversation feel artificially dull by contrast. Stepping away from endless feeds recalibrates joy in real accomplishments.",
      "oneMinuteAction": "Give your dopamine baseline a clean break—enjoy the quiet satisfaction of finishing one real task."
    },
    {
      "categoryTag": "TIME BLOCKING",
      "title": "To-Do Lists Without Time Slots Stay Wishes",
      "sourceInspiration": "Peter Drucker • The Effective Executive",
      "insightBody": "A long list of tasks creates anxiety; assigning a specific 30-minute block on today's clock turns a wish into a real appointment with results.",
      "oneMinuteAction": "Assign an exact start and end time on the clock for your current task—for example, from now until :30."
    },
    {
      "categoryTag": "EMOTIONAL AGILITY",
      "title": "You Don't Have to Obey Every Passing Urge",
      "sourceInspiration": "Acceptance & Commitment Psychology",
      "insightBody": "Thoughts and urges are like clouds passing across the sky—you can notice 'There's an urge to check TikTok' without climbing inside it. Watching an urge pass builds quiet confidence.",
      "oneMinuteAction": "Observe the urge with curiosity, take one deep breath, and watch it shrink."
    },
    {
      "categoryTag": "COMMUNICATION BATCHING",
      "title": "Constant Availability Destroys Deep Contribution",
      "sourceInspiration": "Asynchronous Work Principle",
      "insightBody": "Answering every non-urgent message within 30 seconds trains people to interrupt you while shattering your own creative blocks. Batching replies into set windows serves everyone better.",
      "oneMinuteAction": "Hold non-urgent replies until the end of your current focus window."
    },
    {
      "categoryTag": "LEARNING RETENTION",
      "title": "Active Recall Beats Passive Re-Reading 3 to 1",
      "sourceInspiration": "Make It Stick • Learning Science",
      "insightBody": "Scrolling through educational posts feels like learning, yet evaporates within hours unless retrieved from memory. Testing yourself on one idea cements it permanently.",
      "oneMinuteAction": "Summarize from memory one key idea you learned today in a single clear sentence."
    },
    {
      "categoryTag": "GRATITUDE SHIFT",
      "title": "Gratitude Dissolves Comparison in 30 Seconds",
      "sourceInspiration": "Positive Psychology Research",
      "insightBody": "Social platforms monetize envy by showing curated highlight reels against your ordinary afternoon. Naming three concrete blessings in your real life immediately restores contentment.",
      "oneMinuteAction": "Silently name three specific things in your life right now that you're genuinely thankful for."
    },
    {
      "categoryTag": "CREATIVE CONSTRAINTS",
      "title": "Tight Deadlines Squeeze Out Perfectionist Delay",
      "sourceInspiration": "Parkinson's Law",
      "insightBody": "Work expands to fill the time and distractions allowed for it. Giving a task a crisp 20-minute sprint forces decisive clarity and prevents overthinking.",
      "oneMinuteAction": "Challenge yourself to produce a complete rough draft of your current step in 15 minutes."
    },
    {
      "categoryTag": "PHYSICAL RESET",
      "title": "Posture and Movement Directly Signal Alertness",
      "sourceInspiration": "Embodied Cognition",
      "insightBody": "Slouching over a screen drops oxygen intake and signals drowsiness to your nervous system, triggering cravings for quick stimulation. Sixty seconds of movement wakes your brain naturally.",
      "oneMinuteAction": "Stand up, roll your shoulders back, stretch your chest, and take three full breaths."
    },
    {
      "categoryTag": "LONG-TERM THINKING",
      "title": "Hard Choices Now Create an Easy Tomorrow",
      "sourceInspiration": "Second-Order Consequences",
      "insightBody": "Scrolling feels easy for ten minutes and stressful when deadlines pile up tonight; focusing feels effortful for three minutes and peaceful all evening.",
      "oneMinuteAction": "Choose evening peace right now by finishing the next chunk of your priority task."
    },
    {
      "categoryTag": "DIGITAL HYGIENE",
      "title": "Outrage Is Engineered to Hijack Your Afternoon",
      "sourceInspiration": "Attention Economy Literacy",
      "insightBody": "Posts that spark anger or controversy spread fastest because indignation glues eyeballs to screens. Refusing to rent your emotional energy to strangers protects your peace.",
      "oneMinuteAction": "Invest your emotional energy today exclusively in people and work you can actually impact."
    },
    {
      "categoryTag": "WRITING CLARITY",
      "title": "Writing Down a Problem Solves Half of It",
      "sourceInspiration": "Feynman Clarity Method",
      "insightBody": "Mental fog often comes from holding five variables in your head at once. Writing 'What am I trying to solve, and what's blocking me?' on paper makes the next move obvious.",
      "oneMinuteAction": "Write a one-line statement of the exact problem you're solving next."
    },
    {
      "categoryTag": "RESTORATIVE PAUSES",
      "title": "Hydration Often Fixes Mid-Afternoon Brain Fog",
      "sourceInspiration": "Cognitive Physiology",
      "insightBody": "Even mild 1–2% dehydration measurably reduces concentration and short-term memory, masquerading as boredom or mental fatigue.",
      "oneMinuteAction": "Go drink a full glass of water right now before sitting back down to focus."
    },
    {
      "categoryTag": "DELIBERATE PRACTICE",
      "title": "Lean Into the Edge Where Things Feel Slightly Hard",
      "sourceInspiration": "Anders Ericsson • Peak",
      "insightBody": "Repeating only what is already easy feels comfortable without growing ability; leaning gently into the exact spot that stretches you builds rapid mastery.",
      "oneMinuteAction": "Tackle the one section of your study or work you've been skirting around."
    },
    {
      "categoryTag": "BOUNDARY DESIGN",
      "title": "Saying No to Noise Is Saying Yes to Craft",
      "sourceInspiration": "Steve Jobs • Product Focus",
      "insightBody": "Focus isn't merely saying no to bad distractions—it's saying no to dozens of decent curiosities so your best energy goes into one extraordinary result.",
      "oneMinuteAction": "Park tangential curiosities on a 'Later' note and stay locked on your main objective."
    },
    {
      "categoryTag": "MORNING MOMENTUM",
      "title": "Protect Reactive Mode From Swallowing Creation Mode",
      "sourceInspiration": "Maker vs. Manager Schedule",
      "insightBody": "Once your brain enters rapid reactive mode—skimming feeds and notifications—switching back into deep creative synthesis takes immense effort. Guard creation blocks fiercely.",
      "oneMinuteAction": "Create or build something tangible for 20 minutes before checking any feed."
    },
    {
      "categoryTag": "SELF-COMPASSION",
      "title": "Restart Quickly Without Wasting Energy on Guilt",
      "sourceInspiration": "Resilient Habit Recovery",
      "insightBody": "Perfectionists let one distracted half-hour ruin the whole afternoon out of frustration. Resilient performers simply notice, smile, and restart their focus within ten seconds.",
      "oneMinuteAction": "Treat right now as a clean restart of your day and jump straight into your next task."
    },
    {
      "categoryTag": "SHUTDOWN RITUAL",
      "title": "Clear Stopping Points Make Focus Sustainable",
      "sourceInspiration": "Cal Newport • Work-Rest Boundaries",
      "insightBody": "Your brain focuses far harder when it trusts there is a genuine finish line ahead. Working vaguely into the night encourages daytime procrastination.",
      "oneMinuteAction": "Pick the exact time your work concludes today—and sprint cleanly until then."
    },
    {
      "categoryTag": "SUBTRACTION",
      "title": "Hack Away at the Unessential",
      "sourceInspiration": "Bruce Lee • Philosophy of Simplicity",
      "insightBody": "Mastery rarely comes from adding ten more productivity hacks; it comes from subtracting the three recurring distractions that leak 80% of your focus.",
      "oneMinuteAction": "Notice which app triggered this pause—and enjoy having MakeTheMost guard that door for you."
    },
    {
      "categoryTag": "FINISHING POWER",
      "title": "Ninety-Percent Finished Projects Pay Zero Dividends",
      "sourceInspiration": "Shipping & Completion Mindset",
      "insightBody": "The final 10% of polishing and shipping a task often triggers avoidance because completion invites feedback. Pushing across the finish line builds unstoppable confidence.",
      "oneMinuteAction": "Identify one nearly-done item on your list and take it all the way to 100% done next."
    },
    {
      "categoryTag": "SILENCE & SOLITUDE",
      "title": "Ten Minutes of Quiet Recalibrates Your Compass",
      "sourceInspiration": "Blaise Pascal • Reflections",
      "insightBody": "Pascal observed that much human restlessness stems from an inability to sit quietly in a room alone. Learning to enjoy brief silence makes you immune to algorithmic bait.",
      "oneMinuteAction": "Sit quietly for 30 seconds without touching any button, simply breathing steadily."
    },
    {
      "categoryTag": "HIGH STANDARDS",
      "title": "Excellence in Small Details Builds Self-Respect",
      "sourceInspiration": "Craftsman Ethic",
      "insightBody": "Doing even a small email, assignment, or chore with crisp care reinforces self-respect and momentum for bigger challenges.",
      "oneMinuteAction": "Bring extra care and polish to the very next piece of work you touch."
    },
    {
      "categoryTag": "CURIOSITY VS. DISTRACTION",
      "title": "Replace Endless Grazing With Intentional Questions",
      "sourceInspiration": " Richard Feynman • Inquiry Mindset",
      "insightBody": "Passive feeds spoon-feed random trivia you forget by tonight; pursuing one deep question you genuinely want to understand builds lifelong knowledge.",
      "oneMinuteAction": "Focus on answering one meaningful question in your study or work right now."
    },
    {
      "categoryTag": "ACCOUNTABILITY",
      "title": "Keeping Small Promises to Yourself Builds Trust",
      "sourceInspiration": "Personal Integrity Principle",
      "insightBody": "Confidence grows every time you see yourself keep a commitment you made when nobody was watching. Honoring your focus window is a promise kept to yourself.",
      "oneMinuteAction": "Honor this focus window for the next 30 minutes as a promise kept to yourself."
    },
    {
      "categoryTag": "ENERGY CONSERVATION",
      "title": "Don't Spend Peak Willpower on Trivial Choices",
      "sourceInspiration": "Routine Automation",
      "insightBody": "Routines aren't cages—they are autopilot tracks for recurring habits so your best creativity stays free for original work.",
      "oneMinuteAction": "Follow your planned workflow for the next block without second-guessing it."
    },
    {
      "categoryTag": "GENERATIVE WORK",
      "title": "Create One Thing Before Consuming Ten",
      "sourceInspiration": "Creator-to-Consumer Ratio",
      "insightBody": "Shifting your daily ratio even slightly from pure consumption toward creation—writing, coding, praying, practicing, building—transforms how energized you feel by evening.",
      "oneMinuteAction": "Spend the next 15 minutes producing output before consuming any external media."
    },
    {
      "categoryTag": "STEADY CADENCE",
      "title": "Consistency Beats Heroic All-Nighters",
      "sourceInspiration": "Arthur Ashe & Long-Horizon Mastery",
      "insightBody": "Calm, repeatable daily focus windows build stronger careers, grades, and spiritual depth than frantic last-minute sprints ever can.",
      "oneMinuteAction": "Step calmly back into your steady daily cadence—one focused block at a time."
    }
  ]
}
"""##
}
