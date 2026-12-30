### The head stays within its pace to the end of a get-up

- When a transition is asked to turn the head no faster than a rate (`animator.ease_head_by`), the head's carriage now waits until that turn is over. Before, it came back on at the same time and added up to 0.4 rad/s to it (#1937).
