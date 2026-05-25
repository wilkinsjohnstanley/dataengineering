# Agile vs. Waterfall

## Overview of the Waterfall Model

Waterfall is the traditional, sequential approach to software development. The project flows through a series of distinct phases, each of which must be completed before the next one begins — like water flowing downhill.

The typical phases are **Requirements**, **Design**, **Implementation**, **Testing**, **Deployment**, and **Maintenance**. In a strict Waterfall process, you gather all the requirements first, then design the full system, then build it, then test it, then release it. Each phase produces deliverables that serve as inputs to the next phase, and going back to a previous phase is discouraged because it disrupts the plan.

Waterfall comes from engineering and manufacturing disciplines where changes mid-process are genuinely expensive — you can't redesign a bridge while it's being built. It was applied to software development in the 1970s, and for decades it was the dominant approach. The assumption was that software projects, like construction projects, could be fully planned upfront and executed according to that plan.

---

## Key Differences

The fundamental difference between Agile and Waterfall is how they handle uncertainty.

**Iterative vs. sequential.** Waterfall moves through each phase once, in order. Agile cycles through planning, building, testing, and reviewing repeatedly in short iterations (typically two-week sprints). Each iteration produces a working increment of the product.

**Flexibility vs. rigidity.** In Waterfall, the scope is fixed early and changes are formally managed through change control processes — which usually means they're slow and discouraged. In Agile, change is expected and welcomed. Requirements are continuously refined based on what the team learns as they build.

**Feedback timing.** Waterfall delays feedback until late in the project — stakeholders often don't see working software until near the end. Agile delivers working software every sprint, so stakeholders can see progress, try things out, and provide feedback continuously.

**Risk profile.** Waterfall concentrates risk at the end of the project. You don't find out the software doesn't meet needs until testing or delivery. Agile spreads risk across the entire project by validating assumptions early and often.

**Documentation.** Waterfall relies heavily on detailed upfront documentation — requirements specifications, design documents, test plans. Agile values documentation too, but it favors just enough documentation to support the work rather than comprehensive artifacts that may become outdated.

---

## When Waterfall Might Still Make Sense

Agile is not universally superior. Waterfall can be appropriate when:

The requirements are genuinely well-understood and unlikely to change — think regulatory compliance systems with fixed rules, or hardware interfaces with rigid specifications. When you truly know what needs to be built, upfront planning has real value.

The project has hard external dependencies that require sequential coordination — for example, a system that must integrate with hardware that hasn't been manufactured yet, where the integration spec is locked in advance.

The organization or contract requires fixed-scope, fixed-price delivery. Some government contracts and regulated industries mandate Waterfall-style documentation and phase gates. In these contexts, adopting Agile may require negotiating different contract structures.

That said, even in these cases, many teams adopt hybrid approaches — using Waterfall at the project level for phase gates and contracts, while running Agile sprints within each phase.

---

## Side-by-Side Comparison

| Dimension | Waterfall | Agile |
|---|---|---|
| **Approach** | Sequential phases | Iterative sprints |
| **Requirements** | Defined upfront, locked early | Evolve continuously |
| **Delivery** | Single release at the end | Working software every sprint |
| **Change** | Resisted, formally managed | Expected and welcomed |
| **Customer involvement** | Primarily at the beginning and end | Continuous throughout |
| **Testing** | After implementation is complete | Every sprint, integrated into development |
| **Risk** | Discovered late | Discovered and addressed early |
| **Documentation** | Heavy, comprehensive | Lightweight, just enough |
| **Team structure** | Specialized roles, handoffs between phases | Cross-functional, collaborative |
| **Best suited for** | Stable, well-defined requirements | Evolving requirements, complex domains |

---

## Common Misconceptions

**"Agile means no planning."** Agile teams plan constantly — they just plan in shorter horizons. Sprint planning, backlog refinement, and release planning are all structured planning activities. The difference is that Agile acknowledges that plans change, so it favors frequent, lightweight planning over a single heavyweight plan.

**"Agile means no documentation."** The Agile Manifesto says working software is valued over comprehensive documentation — it doesn't say skip documentation entirely. Agile teams document what's needed (architecture decisions, API contracts, runbooks) and skip what isn't (500-page requirements specs that no one reads).

**"Waterfall always fails."** Waterfall has delivered many successful projects, particularly in domains with stable requirements. The criticism is that it handles uncertainty and change poorly — which happens to describe most software projects, but not all of them.

**"You're either Agile or Waterfall."** Many real-world teams operate somewhere in between. A team might use sprints and standups (Agile) but still have a formal requirements sign-off phase (Waterfall). Purists on both sides might object, but pragmatic teams use what works for their context.

**"Agile is faster."** Agile doesn't necessarily mean the total project finishes sooner. What it does mean is that you deliver value sooner (working software in weeks, not months), get feedback sooner (so you build the right thing), and reduce the risk of discovering major problems late in the process.