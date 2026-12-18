# Code Contribution Policy

Thank you for your interest in contributing to Mongoid.

We are building this software together and appreciate and encourage contributions from the community.

*This policy helps us maintain the reliability, security, and trustworthiness that production applications depend on. Thank you for understanding and for contributing thoughtfully to MongoDB.*

## Overview

* Code contributions require consistent human engagement until the code has been merged.
* A pull request (PR) must establish the problem before describing the solution. Clearly state what is going wrong, for whom, and why it matters now. Maintainers may decline to review code until the problem is justified.
* PRs should abide by the codebase’s pull request template if one exists, otherwise, provide a short summary on what the change resolves.
* You are expected to understand the motivations, design, and complete implementation of your contributions well enough to be able to explain them in your own words.
* Maintainers can close a pull request for any reason, but we’ve listed some common ones below.

## Why

At MongoDB, we believe in maintaining a strong community through emphasis on technical and social standards of engagement within our codebase.

External contributions are expected to be submitted, reviewed, and understood by actively engaged human contributors able to explain their changes.

This policy is intended to uphold a continued understanding of our software to guide development.

## Contribution Standard: Authorship and Understanding

*The guiding principle is understanding and consistent human engagement. Use whatever helps you do good work, but make sure you are present.*

* Your pull request should explain the problem in plain, literal language and justify why it’s worth fixing now.
  * For example:
    * You are a user of this library, and your change fixes a security, correctness, availability, or performance problem you encountered and believe has broader benefit than just yourself.
    * You are a downstream library maintainer and this fixes a problem for your users.
    * Your change addresses an existing Jira or Issue ticket and cites why this ticket is important to you, the contributor.
  * Reference how you came across this issue. Common examples include: a broken recent update, unexpected outcome in a library feature, or a failing workaround.
  * Describe the anticipated end user impact and outline any considered risks to the existing use cases to help maintainers reason about the change.
  * If your pull request text is translated to English, you can provide the original language version alongside the translated text.
  * Disclose if an LLM was meaningfully used.
* Your pull requests should be scoped to solve one problem
  * Common examples include:
    * Add/remove a function
    * Improve performance or readability for a series of method calls
  * Pull request descriptions must state succinctly what problem the PR solves.
  * Abide by the team’s provided pull request template if provided.
  * Please link a GitHub issue or Jira ticket when one exists.
    * We encourage you to file a Jira or Github issue ticket prior to making a complex PR as that can improve pull request review time and quality.
  * Back optimizations with numbers and tests that a maintainer can reproduce on their own, without an LLM.
* You must actively demonstrate a deep understanding of the implementation in your interactions with the maintainers. Keep the following in mind:
  * You must iterate and productively engage in the pull request process.
  * An LLM review does not substitute for self-review. You are expected to review your own code before posting and after each change.
  * You should be able to explain how this problem impacts you.
  * Expect maintainers to ask questions in the pull request. Do not respond with LLM generated text when asked a question.
  * Justify design decisions and note any rejected alternatives.
* Maintainers could decline review for these reasons or similar:
  * They are not satisfied that the author can speak to the change. Showing that understanding is the author's responsibility.
  * The change does not address a clear, defined problem that is demonstrated by the author’s own real use case.
  * If the change results in a large pull request without prior consultation with maintainers of the repository.
  * Lack of human engagement during review.
