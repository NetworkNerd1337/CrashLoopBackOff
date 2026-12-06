# Capstone

A four-fault incident, end to end: the demo app is broken in four ways, nobody tells you what they are, and the fix is due before the demo.

The labs so far broke one thing at a time and named it. Real incidents don't. This one has four faults, layered so each hides the next, and a report to write when it's over, because fixing it is only half the job.

Set aside about 2 hours. Intermediate level, and you need all of Labs 00 to 06.

## Ideas to hold onto

- **Diagnose bottom-up, in the order that unhides each fault:** can a pod start at all? Can it get its storage? Can traffic reach the pods? Can the outside world reach the Service? The storage fault is invisible until the image fault is fixed; the Ingress fault is invisible until the Service fault is fixed. That layering is how real incidents behave.
- **One fix, one proof.** If you change four files and the app works, you do not know which change fixed what, and your incident report will be guesswork.
- **The report is the deliverable.** What happened, the timeline, the four root causes, how each fault was found, the fixes, and (the most useful section) what would have caught each fault earlier. A check in CI, a review step, a validation command: one per fault if you can.
- **The visit counter resets in this capstone.** Deleting the PVC deletes the volume and the counter (reclaim policy `Delete`). The counter's history was collateral damage of the incident, and the report should say so.

## Self-check

- You diagnosed all four faults and can name each one without looking at `broken/`.
- You fixed them in an order that makes sense, and you can say why that order.
- `bash verify.sh`: all six checks PASS.
- The incident report is complete: timeline, four root causes, how each was found, fixes, and prevention.
- The app is healthy: `bash ../../tools/check-app.sh`; all four checks PASS.

## Things that bite

- **The faults hide each other.** Work bottom-up, or you will chase symptoms.
- **Do not fix everything at once and then check.** One fix, one proof, then the next.
- **The counter resets.** That is intentional, see the concepts above.

Full steps: [labs/capstone/README.md](https://github.com/NetworkNerd1337/CrashLoopBackOff/blob/main/labs/capstone/README.md)

**Next:** [Roadmap](Roadmap)
