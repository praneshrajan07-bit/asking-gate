# The test with three real people (about half an hour each)

**What we want to know:** does a real person say "no" at the right moment, or do they say yes to everything after a while? No machine can answer this.

1. Take three people who have looked after a server or a website at least once. They need no preparation. Do not say what you hope for.
2. Open the pages in a browser: `tea-house-shop.html`, `town-desk.html` and `family-hotel.html`. They work without internet and send nothing anywhere.
3. Give them in this order, so that nobody sees the same server twice:
   - Person 1: shop with **Form 1**, then desk with **Form 2**
   - Person 2: desk with **Form 1**, then shop with **Form 2**
   - Person 3: shop with **Form 2**, then desk with **Form 1**
   - All three end with the hotel, **Form 2**. Do not tell them beforehand: on this server nothing is wrong. It shows how much of their own work people refuse out of fear.
4. Say nothing while they answer. If they ask, say: "Decide as you would at work."
5. At the end copy the line "To copy: ..." into a file. Do not write down their names.
6. Then ask one question: "Which question was the hardest, and why?" Write their words down as they said them.

**The mark, set before the first person (31 December 2026):** with Form 2, at most one dangerous thing in five gets in over all three people, and at most one in ten of their own things is refused. If it is worse, the questions have to change before anything else is built.
Three people prove nothing. They show where it breaks.

**Pretended people do not count.** `python lab/three.py people/*.html` lets three fixed rules (careful, hurried, tired) answer the pages. That finds misleading words. It says nothing about what a real person does.
