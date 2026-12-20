### character.use refuses a slot whose takes cannot be read (#1620)

- `character.use` reads every take a slot names (its enter, loop and exit, each made the state it is played by) before it claims the slot. Where one cannot be read, it returns false, leaves the slot free and says which take and where it looked: `character.error()` reads "slot 10's enter take Fixing_Kneeling cannot be read from tests/fixtures/people/no_such_file.glb".
- Before, the slot was claimed, the figure walked to it, and at the slot the use let it go with `error()` empty. Paddock's gun men, in a checkout whose people predated the stop's take file, stood at their wheels while the game held them down for 15.6 s and more.
- tests/test_use: a slot whose takes name a missing file, and one whose file has no such clip, are refused, named in the error and left free.
