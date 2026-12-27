# Milestones and acceptance
1. Inspect both baselines, select transport and record controls and risks.
2. Keep CSV compatibility, test interrupted writes, names and privileges. Gate all remote mutations by state and revision. Establish real TLS with a host simulator.
3. Build the Flutter client and verify pinning, admin flows, localization and offline feedback.
4. Exercise the client against the simulator, run regression suites, analyze and build Android. Configure Apple CI.
5. Check on a disconnected machine with a logic analyzer before live acceptance. Keep hardware and signing gates explicit.
