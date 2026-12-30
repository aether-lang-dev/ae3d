### A mesh drawn as clusters keeps each model's own materials (#2132)

- A graph of clusters is found by its mesh and by how the model's groups split
  it, and a model whose groups change asks for its own. Models of one mesh
  shared the first one's split, so one of two materials was drawn whole in the
  second, and its last copy by the next model's draw.
