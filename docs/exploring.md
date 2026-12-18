# Exploring the data

Ilex summarizes your labels as you go, so you can see in the field how much damage there is and where. These summaries are for a first look; for analysis, [export the data](exporting.html) and work in R.

## The Trees tab

![The Trees tab: herbivory summary and the list of trees.](media/03-tree-list.png){width=300px}

The top of the Trees tab summarizes every labelled leaf on the phone:

- the ring and the large figure give the share of labelled leaves with any herbivory, and how many leaves and trees that covers;
- one bar for each sex (Female, Male, Unknown) shows the same breakdown for that sex's trees;
- the legend gives the number of leaves in each category.

Each leaf counts once, in one category: *No herbivory*, a single damage type (*Miner*, *Miner out*, *Chewing*), or *Multiple damage* when it has more than one. A leaf labelled *Unknown* is in a category of its own; it counts as labelled but not as damaged.

Below the summary is the list of trees, each with its sex, the leaves and seeds collected for the lab, and the number of labelled leaves. Tap a tree to open it; swipe left to delete it.

## Explore

![Explore, with land cover looked up for all seven trees.](media/07-explore.png){width=300px}

Tap **Explore Data** under the summary for charts across trees.

**Herbivory by Sex.** Each dot is one tree: the share of its labelled leaves with herbivory. The bar marks the mean for each sex.

**Land Cover within 250 m.** How many trees have land cover so far. Ilex looks it up for every located tree when you open Explore. **Gradient** picks the land-cover group the next charts use:

| Gradient | NLCD classes included |
|---|---|
| Forest | deciduous, evergreen and mixed forest; woody wetlands |
| Developed | developed open space and low, medium and high intensity |
| Agriculture | pasture/hay, cultivated crops |
| Open | barren land, scrub, grassland and sedge, lichens, moss |
| Water & wetland | open water, ice and snow, emergent herbaceous wetlands |

**Herbivory vs (gradient).** Each tree's herbivory against the share of the chosen land-cover group around it, coloured by sex. A dashed least-squares line is drawn for each sex with three or more trees. This is a first look, not a test.

**(Gradient) Around Each Sex.** The share of the chosen land-cover group around each tree, by sex, with the mean marked.

**Land Cover Around Each Tree.** Every land-cover class around each tree, one bar per tree, sorted by the chosen gradient.

## Map

![The map, with trees coloured by sex.](media/08-map.png){width=300px}

The **Map** tab shows every tree that has a position. The legend at the bottom switches the markers between **Sex** (♀, ♂ or ? for unknown) and **Herbivory** (a small ring of each tree's damage). The globe button switches between the standard map and satellite imagery, and **+** adds a new tree at your current position (see [Adding a tree](sampling.html#adding-a-tree)). Tap a marker to open that tree.

## Search

![Search, before anything is typed.](media/09-search.png){width=300px}

Before you type anything, **Search** lists the most recently updated trees. Type to find trees by label, collector, or any text in the tree, branch or leaf notes. The scope bar narrows the results to one sex.
