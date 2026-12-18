# Sampling a tree

Each tree is sampled the same way: add the tree and let it fix its position, fill in the tree details, then for each branch photograph a card of its leaves and label the damage on each leaf.

## Adding a tree

Open the **Map** tab and tap **+** (Add Tree). Ilex makes a new tree, numbered with your initials and the next tree number (RD-10, say), and opens its page. The tree starts collecting GPS readings right away. Stand at the trunk until the position saves itself, after the number of readings set in [Settings](index.html#settings) (20 by default, about one a second, keeping only readings better than 20 m). **Finish Now** saves the position early from the readings so far.

The tree is saved as soon as it is made; there is nothing else to save. To delete a tree, swipe left on it in the Trees list.

## The tree page

![A tree's page, from the photo at the top to its land cover.](media/04-tree.png){width=300px}

From top to bottom:

**Summary.** The tree photo (if there is one) with the tree's label, sex and position. The ring shows the share of labelled leaves with herbivory, broken down by damage type, with the counts listed below it.

**Tree.** Sex (Unknown, Male or Female), trunk diameter at breast height in centimetres, and free-form notes.

**Photo.** Take or choose a photo of the whole tree, or remove it.

**Collected for the Lab.** How many leaves and seeds you took from this tree for later work in the lab. These are counts, separate from the leaves photographed on cards.

**Branches.** One row for each compass direction (North, East, South, West) with the number of leaves labelled so far. Tap a direction to sample that branch.

**Location.** The averaged latitude and longitude, the GPS accuracy, the spread of the readings around their average, and how many readings were used. **Re-capture Location** starts a new run of readings.

**Land Cover within 250 m.** The share of each NLCD 2021 land-cover class within the chosen radius of the tree, as a bar and a list. Classes under 5% are left out of the list. This needs a position, a network connection, and land cover turned on in Settings.

## Sampling a branch

![A branch with two processed card photos and eleven labelled leaves.](media/05-branch.png){width=300px}

### Photographing the card

Print the [holly herbivory card](media/holly-card.pdf) (PDF, US letter) at 100%, with no scaling or "fit to page", so the corner markers end up 165.1 mm apart across and 228.6 mm apart down. Ilex measures leaf areas from that spacing.

Lay the branch's leaves on the card:

- flat, upper side up, and not touching one another;
- inside the corner guides;
- with all four square corner markers in view.

Photograph the card from straight above, in shade or even light and without flash. Tap **Photograph Card** to use the camera, or **Choose Card Photos** to pick photos you've already taken. A branch can have several card photos if its leaves don't fit on one card.

Ilex finds the four markers, straightens the photo to the card, finds each leaf, cuts it out, and measures its area in cm² from the card's known size. Each card photo then shows what it found: for example, *6 leaves · 4 of 4 markers*. A note appears when something needs attention, such as leaves running past the guides that may have been cut off. Press and hold a card photo and choose **Process Again** to run it again.

If the cut-outs look wrong, the **⋯** menu at the top of the branch page can **Re-Extract Leaves** from the kept card photos, or **Delete Cut-Outs** to remove them all and start again.

### Labelling leaves

![Labelling a leaf: two miners and chewing.](media/06-leaf-scoring.png){width=300px}

Tap **Label Leaves** to go through the branch's leaves one at a time. Each leaf shows its cut-out; tap it to view it full screen and zoom in. Below the leaf is a row of five buttons:

| Button | Label | Kind | Meaning |
|---|---|---|---|
| Leaf | No herbivory | on or off | No herbivore damage. Clears the damage labels. |
| Scribble | Miner | count | Intact *Phytomyza ilicicola* blotch mines; each is about one larva. |
| Scissors | Miner out | count | Mines that are empty or torn open; the larva has left or been taken. |
| Dashed circle | Chewing | on or off | Missing tissue at the edge or holes through the leaf. |
| Question mark | Unknown | on or off | Kept, but left out of training until someone resolves it. Clears the others. |

Tap an on-or-off button to turn it on or off. Tap a count button once for each mine; the count shows on the button. Press and hold a count button to **Remove One** or clear it. The labels on the leaf are listed under the buttons, and you can add notes about the leaf.

**Next Leaf** moves on, and becomes **Finish** on the last leaf. The trash button discards the current cut-out (for example, a piece of debris that was mistaken for a leaf). **Done** returns to the branch at any time; labels are saved as you go.

Back on the branch page, each leaf is listed with its area and labels, and a ring summarizes the branch's herbivory.
