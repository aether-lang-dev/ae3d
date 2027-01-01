### Tyre pressure and suspension travel

- Coupled suspension now uses the tyre's pressure-adjusted radius throughout the step (#2283). A leaking tyre loses support as it shrinks. A flat tyre beyond the strut's reach carries zero load. The ray and cylinder tests cover the leak, blowout and replacement.
- The native library build reuses one host lookup and gets library names in the shell. A link fixture counted four external host and name lookups falling to one for macOS and Linux, and three to one for MinGW, with identical linker arguments.
