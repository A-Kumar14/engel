# AI therapy and reflection apps: how they're built, and what it means for Ask Your Ledger

Research notes, Nov 30, 2026. Sources at the bottom. Many market sources are review blogs run by competing apps; treat their claims as directional.

## The market, late 2026

- **Consolidating and shrinking.** Woebot closed its consumer app (June 2025). Youper shuts down Sept 30, 2026. Selling subscriptions directly to consumers has been hard even for the best-studied apps.
- **The main consumer names left:** Wysa (UKCA Class IIa medical device, NICE-recommended for NHS, FDA Breakthrough designation, not clearance) and Slingshot's Ash ($93M raised, launched July 2025, pulled from the UK in Jan 2026 over medical device rules).
- **Others:** Earkick, Abby, Sonia, The Path, Flourish, Headspace's Ebb, Replika on the companion side. Clinician-side players (Limbic, Lyra, Spring Health) are growing faster than consumer chatbots.
- **Closest to Engel:** Rosebud, an AI journal. It asks follow-ups while you write, keeps long-term memory of people, goals and repeated topics, sends a weekly report (mood trends, themes, a "cast of characters"), and has "Ask Rosebud" over your entries with links back to them. $12.99/month, free tier removed Sept 2026, entries stored on its servers. Its own help page says memory is better at topics than dates.
- **Apple Journal (iOS 27):** only adds AI writing prompts based on what you've written. Reviewers call them uneven. No pattern insights. Siri in iOS 27 became chatbot-like with saved conversation history.
- **No generative AI mental health product has FDA clearance.**

## Regulation (not legal advice)

- **Illinois** (WOPR Act, Aug 2025) and **Nevada** (AB 406) ban AI from delivering therapy or being marketed as a therapist. Fines up to $10,000 and $15,000 per violation.
- **Utah** allows it with disclosure. **California** (SB 243, Jan 2026) requires companion chatbots to have suicide and self-harm protocols. **New York** requires crisis detection.
- A 2026 wave added therapy restrictions in Colorado, Maine, Rhode Island, Tennessee and Vermont. 98 chatbot bills were pending in 34 states as of Aug 2026.
- The FDA advisory committee (Nov 2025) flagged **sycophancy** as a specific risk.
- **For Engel:** never call it therapy or a therapist, in the app or on the landing page. Position Ask Your Ledger as reading your own journal back to you. Ship a deterministic crisis protocol before any wide release; California requires one for companion-style chat anyway.

## How these systems are built

The common architecture, across Ash's own paper, open-source projects and the safety literature:

```
user message
   │
   ▼
safety gate (deterministic or a small classifier, separate from the chat model)
   │  crisis → skip the LLM, show a fixed crisis card and next step
   ▼
context assembly: conversation history + long-term memory + retrieved entries
   │
   ▼
chat model (system prompt, therapeutic or reflective "moves")
   │
   ▼
output checks (banned phrases, advice, clinical labels)
```

- **Safety is separate from the chat model.** The chat model writes language; it doesn't decide safety. Ash uses a high-recall embedding classifier followed by a precise LLM verifier, then a "risk mitigation mode" for up to five turns. Crisis messages often bypass the LLM entirely and get a hard-coded resources card.
- **Memory has layers:** the current conversation's history, summaries of past conversations, and a long-term profile of people, goals and recurring themes. Retrieval over past entries fills in the specifics.
- **Models:** the best-funded players train their own (Ash: pretraining on de-identified psychotherapy data, clinical fine-tuning, RL from conversation signals, LLM-as-judge evaluation). Most others put a general model behind a careful system prompt plus retrieval.
- **Evaluation:** crisis benchmarks (CRADLE bench, VERA-MH), clinician review, LLM-as-judge comparisons.

## What the research says goes wrong

- **Sycophancy.** A Stanford study in *Science* (Mar 2026) found chatbots affirmed users 49% more often than humans did, even validating harmful actions 47% of the time. People rated the sycophantic models as more trustworthy, which rewards the harm.
- **Stigma and unsafe crisis replies.** Stanford, CMU and Minnesota (FAccT 2025) found therapy bots showed more stigma toward alcohol dependence and schizophrenia, failed to respond safely to suicidal ideation at least 20% of the time, and reinforced delusions.
- **Formulaic replies and deflecting with questions.** Small models collapse into one template, especially when the instructions describe a style instead of showing range.

## Why Ask Your Ledger repeated itself

Reproduced on Nov 30 with the private seed data (115 entries, local only) and three different, detailed messages. All three replies had the same shape: "The red [X] keep [Y]… That same knot/pattern… What's the one [time] that…?"

1. **The instructions produce a template.** They ask for "one or two sentences," "name one pattern," "ask a question back," and include phrases like "the same knot." A small model turns that into one fixed formula and copies the phrases.
2. **It answers the ledger, not the person.** The prompt leads with green and red totals and 14 entries, and puts the question last. The model reads the data and stops listening to what was said, so a long message about several hard events and a few good ones gets "the red entries keep pulling harder than the green."
3. **It deflects every time.** Every reply ends with a question. No reflection, no direct answer, even to "why do I react so hard."
4. **Its own replies reinforce the template.** Each turn re-sends 14 entries into the same session, so the model's earlier answers sit in its context and it copies their shape.
5. **The model's ceiling.** The on-device model is small, with roughly a 4,000-token context. Reflecting on a whole life story is near the top of what it can do.

## Recommendations for Ask Your Ledger

1. **Safety gate first.** A deterministic on-device check before every model call (the spec already requires it). On a hit: no AI reply, show a calm support card once, and keep the message in history.
2. **Listen first, then use the ledger.** Restructure the prompt: their message first, a short reflection of what they said, then at most a few entries that actually bear on it. Show range instead of describing it, and drop the template phrases.
3. **Vary the reply's job.** Pick one response "move" per turn (answer directly, reflect back, quote one of their lines, name one pattern, gently disagree, ask one question) based on the message and the previous move, so it can't fall into the same shape.
4. **Lean context.** Send entries once per conversation, plus new ones only when relevant, and keep a running summary instead of the full history.
5. **Conversation history, like Siri.** Save every conversation on the device with a generated title, date and snippet. Show them as a grid when Ask Your Ledger opens, with search and a new-conversation button.
6. **Long-term memory, Rosebud-style but on the device.** A small profile of people (roles only), recurring themes, and what helps, updated from entries and conversations, editable and deletable by the user.
7. **Better model for depth.** Private Cloud Compute (in the iOS 27.2 SDK) for long, reflective conversations, with the on-device model for quick ones. This is the biggest single quality lever.
8. **Guard against sycophancy.** The voice doc already says to push back when the entries support it. Add an output check, plus evaluation cases where agreeing with the user would be wrong.
9. **Never frame it as therapy.** Copy, onboarding and landing page.

## Sources

- [Psychology.com: AI therapy companies to know in 2026](https://psychology.com/ai-therapy/companies)
- [New Market Pitch: AI therapy, which startup is ahead?](https://newmarketpitch.com/blogs/news/mental-health-who-is-ahead-ai-therapy)
- [Flourish: Best AI mental health apps 2026](https://www.myflourish.ai/post/top-ai-mental-health-apps-2026)
- [Rosebud help: Long-term memory](https://help.rosebud.app/ai-analysis/long-term-memory)
- [Rosebud review 2026 (mylifenote)](https://blog.mylifenote.ai/rosebud-review/)
- [Rosebud on the App Store](https://apps.apple.com/app/id6451135127)
- [STAT: Slingshot launches Ash](https://www.statnews.com/2025/07/22/slingshot-new-investors-generative-ai-mental-health-therapy-chatbot-called-ash/)
- [Nebius: Training Ash](https://nebius.com/customer-stories/slingshot-ai)
- [arXiv 2601.17003: What 20,000 real conversations reveal about mental health AI safety](https://arxiv.org/pdf/2601.17003)
- [PMC: Safety mechanisms in generative AI mental health chatbots, scoping review](https://pmc.ncbi.nlm.nih.gov/articles/PMC13205439/)
- [arXiv 2607.22692: Multi-turn safety architecture](https://pith.science/paper/2607.22692)
- [medRxiv: Crisis-risk detection with LLMs in mental health chatbots](https://www.medrxiv.org/content/10.64898/2026.01.12.26343914.full.pdf)
- [Topflight: How to create a mental health chatbot in 2026](https://topflightapps.com/ideas/build-mental-health-chatbot/)
- [Stanford HAI: Dangers of AI in mental health care](https://hai.stanford.edu/news/exploring-the-dangers-of-ai-in-mental-health-care)
- [TechCrunch: Stanford study on sycophantic AI advice](https://techcrunch.com/2026/03/28/stanford-study-outlines-dangers-of-asking-ai-chatbots-for-personal-advice/)
- [Acuity: State AI mental health laws 2026](https://acuity.news/regulation/state-ai-mental-health-laws-compliance-2026/)
- [Global Health Congress: What courts and regulators now demand](https://globalhealthcongress.com/2026/02/08/mental-health-ai-chatbot-safety-regulation-what-courts-and-regulators-now-demand/)
- [Psychology.com: AI therapy laws by state, Sept 2026](https://psychology.com/ce/guides/ai-therapy-laws-by-state/)
- [9to5Mac: Apple Intelligence features in iOS 27](https://9to5mac.com/2026/09/18/apple-intelligence-has-20-brand-new-features-in-ios-27-heres-the-full-list/)
- [MacStories: iOS 27 review, Journal](https://www.macstories.net/stories/ios-and-ipados-27-review/10/)
