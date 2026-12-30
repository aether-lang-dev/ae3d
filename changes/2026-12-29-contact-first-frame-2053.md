### Fixed

- **A captured foot is planted from the first frame it stands, to the last (#2053).** In a take that travels, a foot's contact was read from its ball's speed over the frames either side, so the frame it landed on, with the landing on one side of it, counted as moving. A foot that came in at 3.2 m/s was planted a frame late, and drawn 24 mm over its place on that frame. A frame now counts when the ball stands on either side of it. A foot dragged along the floor still does not.
