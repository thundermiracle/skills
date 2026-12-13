---
name: avoid-ai-writing-signs
description: Draft and revise prose so it avoids the patterns that Wikipedia's "Signs of AI writing" guide catalogs in chatbot text, such as inflated significance, vague attribution, formulaic contrasts and lists of three, clusters of AI vocabulary, hedging disclaimers, leftover chatbot phrases, mechanical Markdown, and unverifiable citations. Use when writing or editing text for readers (documentation, READMEs, articles, blog posts, reports, emails, release notes, commit messages, PR descriptions, review comments) in English or Japanese, and when asked to check a draft for AI-sounding writing.
license: CC-BY-SA-4.0
---

# Avoid AI Writing Signs

## Overview

Wikipedia editors maintain a field guide to the habits of chatbot-written text, [Signs of AI writing](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing). This skill turns it into rules for drafting and revising. Because it adapts the guide, every file in this folder is licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), not under the repository's MIT license. Attribution is in `references/patterns.md`.

Most of the signs have one cause. A language model drifts toward the most statistically likely wording, so a specific fact turns into a generic, positive statement that would fit almost any subject. The guide's example is a person who invented the first train-coupling device being described as "a revolutionary titan of industry". Keeping the specific fact prevents most of the signs from appearing at all.

Treat each sign as a symptom of a sentence with nothing in it. Swapping a flagged word for a synonym leaves the sentence empty. Surface habits also shift between model generations. The Wikipedia article about the guide notes that the deeper traits (undue emphasis on symbolism and importance, the rule of three, negative parallelism) outlast surface ones such as em dashes, and the guide adds, in a passage it tags as needing a citation, that some models reportedly tuned to avoid em dashes now overuse commas and periods instead. Fix the sentence itself, usually by adding the missing fact or by deleting the sentence.

The full catalog, with watch-word lists and before/after examples, is in [references/patterns.md](references/patterns.md). For Japanese text, also read [references/japanese.md](references/japanese.md).

## Workflow

1. Before drafting, gather the material: names, numbers, dates, and what each source actually says. Decide who will read the text and where it will appear (rendered Markdown, a plain-text email, a wiki page, a commit message).
2. Draft from that material and put the main point first. Where you have nothing specific to say about a topic, leave the topic out. Filling the gap with a general statement produces most of the signs below.
3. Revise against the checklist below. Do this for anything that will be published or sent; a one-line chat answer does not need it. If the text is in a file and a shell is available, the grep commands at the end of `references/patterns.md` flag lines to reread.
4. For each flagged passage, ask what the specific claim is. Rewrite the sentence around that claim, attribute the claim to a named source, or cut the sentence.
5. Reread as the intended reader. A paragraph that could move into an article on a different subject with only the nouns changed is still generic.

## What to write

The guide lists features that are more common in human writing than in chatbot text. Use them:

- Use "is", "are", "has" and "there is". "Serves as", "stands as", "represents", "boasts", "features" and "offers" usually mean one of them.
- Use plain verbs: "wrote" for "authored", "moved" for "relocated", "used" for "utilized", "tried" for "attempted", "died" for "passed away".
- Make definite statements when a source supports them: "was the first", "is the only", "one of the largest".
- Keep ordinary qualifiers such as "perhaps" or "tends to" where they are accurate. There is no need to strip every hedge.

Rules that remove most of the signs:

1. Name the specific thing: the number, the date, the person, the result. If you cannot, shorten the sentence or drop it.
2. Report what happened and let the reader judge how much it counts. If a judgment of importance belongs in the text, attribute it to a named source that makes it.
3. Attribute precisely: name the source and say what it said. A single source is "a 2023 survey by the city council", not "experts" or "several studies". Do not credit a source with analysis it does not contain.
4. State relationships directly: "was CEO of", not "was associated with the leadership of".
5. Let the content set the structure. Use a contrast only when the reader holds the view you are correcting. List as many items as there are. Stop when the content ends, without a recap.
6. Format for the destination. Use Markdown only where it renders. Prefer paragraphs to bullets when the ideas connect. Use bold rarely, and never as a label at the start of every bullet.
7. Deliver only the deliverable: no chat openers or closers, notes to the user, placeholders, or working notes.
8. Cite only sources you have opened and checked against the exact claim.

## Revision checklist

Grouped by when the guide observed each sign. Full watch-word lists are in `references/patterns.md`.

Most common in new AI text as of October 2026, according to the guide:

- Disclaimers about missing information ("based on available information", "while specific details are limited", "not widely documented", "does not by itself establish", "should be treated as ... rather than ..."). If the reader needs to know that something is unknown, say so once, plainly. Never guess what the missing information "likely" is.
- Vague association ("associated with", "in connection with", "connected to") where the actual role is known.
- Stress on what records say ("databases identify X as", "is listed in", "their professional profile lists"). State the fact and cite the record.
- Markdown in places that do not render it.
- Formulaic change summaries. See the section on commit messages below.

Also reported in recent output:

- Stress on coverage and online presence ("independent coverage", "featured in national media outlets", "trade publications", "maintains an active social media presence"). Report what the coverage said, not that it exists.
- "Y rather than X" and other contrasts aimed at a view nobody stated.
- The newest vocabulary list, which comes from a source the guide marks as possibly unreliable: challenge, clearer, dependable, echoed, foster, leverage, matters, multifaceted, practical, prioritize, quietly, steady, universally. The same source describes heavy use of periods and commas, with sentences held to 8–20 words.

Long-running signs:

- Inflated significance ("stands as a testament", "plays a pivotal role", "marks a turning point", "reflects broader trends", "evolving landscape", "has shaped conversations about").
- Analysis tacked on with an -ing phrase ("..., highlighting its importance", "..., reflecting ...", "..., underscoring ...", "..., contributing to ...", "..., ensuring ...").
- Negative parallelisms ("not only ... but also ...", "It's not X, it's Y", "no X, no Y, just Z").
- Triads by reflex, especially three adjectives in a row.
- Copula substitutes ("serves as", "functions as", "holds the distinction of being", "boasts").
- A formula section on challenges ("Despite its ..., X faces several challenges ... Despite these challenges ...", "Future outlook"). Discussing real problems is fine. The formula is the sign.
- "X and Y" headings, above all "Awards and recognition".
- Several words from the AI vocabulary list in one passage: additionally, align with, bolstered, crucial, delve, emphasizing, enduring, enhance, fostering, garner, highlight, interplay, intricate, landscape, meticulous, pivotal, robust, showcase, tapestry, testament, underscore, valuable, vibrant. One of them is not a problem. A cluster is one of the strongest signs.
- Mechanical formatting: bold scattered through prose, bold labels on bullets, Title Case headings, emoji in front of headings or bullets, a heading that repeats the document title, skipped heading levels, headings that contain only other headings, small tables that would read better as a sentence.
- Em dashes as the default way to join clauses, often with spaces around them. Use a comma, colon, parentheses or a new sentence where one fits. The guide files this sign as historical (2022 to September 2026) because some newer models reportedly avoid dashes, but it also cites a July 2026 study in which Claude was the only current model that used more em dashes than professional writers. A Claude draft needs this check every time.

Mostly from older models, still worth a scan:

- Vague attribution, a section the guide marks as outdated ("experts argue", "observers have cited", "industry reports", "several sources" for one or two). Rule 3 above applies regardless.
- Brochure tone ("nestled", "in the heart of", "boasts a", "rich", "renowned", "groundbreaking", "diverse array", "commitment to").
- "In summary", "In conclusion", "Overall", and paragraphs that end by restating their first sentence.
- "It's important to note that ..." and similar asides to the reader.
- Knowledge-cutoff statements and refusals ("as of my last knowledge update", "as an AI language model").
- Elegant variation: a new name for the same thing in each sentence. Repeat the noun or use a pronoun.
- Text that stops mid-sentence.

Never in a deliverable:

- Chat phrases ("Certainly!", "Of course!", "You're absolutely right!", "I hope this helps", "Let me know ...", "Would you like ...", "Here is a ...", "In this section, we will discuss ...").
- Placeholders ("[Your Name]", "INSERT_SOURCE_URL_##", "PASTE_SPOTIFY_TRACK_URL_HERE", "2026-XX-XX", "example.com/source1", "Add if available with citation").
- Tool residue in links and citations ("utm_source=chatgpt.com", "utm_source=openai", "utm_source=copilot.com", "referrer=grok.com", "contentReference[oaicite:1]", stray "↩").
- Citations that fail a check: links that never existed, DOIs that resolve to a different paper, ISBNs with a bad checksum, book citations without page numbers, references listed but never cited.

## Commit messages and PR descriptions

The guide's section on Wikipedia edit summaries applies to any summary of a change, changelogs included.

- Say what changed and why, in the project's usual format. "Add Windows install steps to README" tells the reader more than "Improve README for clarity".
- Drop verbs that name no specific change (refined, enhanced, enriched, streamlined, improved, revised), especially with "for clarity", "for flow" or "for consistency".
- Drop assurances that the change follows the rules ("ensured adherence to the style guide", "in compliance with best practices"). The more of them in one message, the stronger the sign.
- Mention what you left unchanged only when a reviewer would otherwise ask. "No behavior change" on a refactor helps the reviewer. "While preserving the existing structure" on every commit is filler.
- Describe tests by what they check. Calling them "comprehensive", or announcing that content is "verified" or "sourced", adds nothing.
- "Addressed review feedback" says nothing on its own. Say what changed.

## Replies and review comments

From the guide's notes on chatbot-written discussion comments:

- Answer the point directly. A short reply needs no headings and no bullet structure.
- Show that you read the work by being specific. "I have carefully reviewed ..." shows nothing.
- Skip apologies for inconvenience you "may have" caused, and the customer-service tone in general.
- End without offering more help or asking for feedback, unless you need an answer.

## Avoid overcorrecting

The guide has a section on indicators that do not work, and its caveats apply to writing too.

- Density is the sign. One "crucial" in a long document is fine, and words have literal senses (an underscore character, landscape page orientation).
- Correct grammar and a formal register are common in human writing. So are transitions such as "however". Keep them where they fit.
- Never add errors or forced casualness to sound human.
- Don't trade a habit for its mirror image. "Y rather than X" is the same move as "not X but Y", and a synonym for "delve" is still padding if the sentence says nothing.
- Don't force every sentence into one length band or ban a punctuation mark outright. Let sentence length follow the content.
- Three real items make a fine list. The sign is padding a list to reach three.
- Mentioning limitations and problems is fine. The sign is the template around them.

## Scope and disclosure

- The vocabulary lists are English. The structural signs apply in any language: inflated significance, vague attribution, formula contrasts and sections, padding, chat leftovers, mechanical formatting. `references/japanese.md` maps them to Japanese. That mapping is this skill's own adaptation and is not part of the Wikipedia guide.
- Items that only make sense on Wikipedia (wikitext markup, Articles for Creation templates, speedy-deletion criteria) are summarized in `references/patterns.md` and left out here.
- This skill is about the quality of the writing. Where a venue requires disclosure of AI assistance, disclose it.

## Output

- When writing, deliver only the text. Don't add a note saying it avoids AI patterns; the guide flags that kind of self-assurance in edit summaries.
- When reviewing a draft, quote each problem passage, name the pattern, and give a rewrite or say to cut it. Return a revised version if asked.
- When editing someone else's text, keep their voice and change only what the checklist catches. A sudden shift in style is itself one of the signs the guide lists.

## Example

Before:

> Founded in 2015, Acme Robotics stands as a testament to innovation in the evolving landscape of industrial automation. Its flagship arm is fast, precise, and reliable, and the company has been featured in national and trade media outlets, underscoring its pivotal role in the industry. Despite facing challenges such as supply-chain disruptions, Acme continues to thrive.

After (assuming the writer has these facts; without them, the paragraph should get shorter):

> Acme Robotics, founded in 2015, makes welding arms for car plants. Its A3 arm repeats a weld to within 0.02 mm, and three Japanese automakers use it. A chip shortage stopped production for four months in 2022.
