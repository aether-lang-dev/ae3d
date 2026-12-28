### A glpass whose context is lost no longer reads a list the program has freed

- `glpass.pass_lost` had the next draw send every list again from the
  program's own memory, which the program had been told it could free after the
  first draw. The pass now keeps a copy of what it sent, as `ae3d.vkpass` does,
  and sends that. `tests/test_glpass.ae` writes over the list between the two.
