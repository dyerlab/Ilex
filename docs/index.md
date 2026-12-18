# Ilex Herbivory Sampler

Ilex is an iPhone app for recording insect damage on American holly (*Ilex opaca*) in the field. At each tree you record its sex, size and position, photograph leaves laid out on a printed card, and label the damage on each leaf. The app averages GPS readings to place each tree, cuts each leaf out of the card photo and measures its area, and summarizes herbivory by tree, by sex and against the land cover around each tree. Everything stays on the phone until you export it as a zip of CSV files and images that can be read straight into R.

For field work you need the app and printed copies of the [holly herbivory card](media/holly-card.pdf).

The guide has four parts:

- **Getting started** (this page): first launch and settings.
- [**Sampling a tree**](sampling.html): trees, branches, card photos and leaf labels.
- [**Exploring the data**](exploring.html): the herbivory summary, Explore, the map and search.
- [**Exporting and importing**](exporting.html): the export zip, its files and columns, and reading it in R.

## First launch

![The welcome screen.](media/01-welcome.png){width=300px}

The first time Ilex opens it asks for two things.

**Your initials.** New trees are numbered with them (RD-1, RD-2, …), and they appear in the names of your export files. You can leave this blank and set it later in Settings.

**Location.** Ilex uses the phone's position only to place trees. Each new tree averages a run of GPS readings, and the positions stay on the phone until you export them. Without location permission you can still record trees, but they won't appear on the map or get land cover.

The welcome screen also shows the phone's **collector ID**. Ilex makes this random identifier once for each phone and stamps it on every tree and every leaf label. It contains nothing personal; its job is to keep data from several phones apart when they are combined, even if two people share initials.

Enter your initials and tap **Start Sampling** to go to the Trees tab. **Skip** goes there without initials.

## Settings

![Settings.](media/11-settings.png){width=300px}

**Collector.** Your name or initials. Changing them affects new trees only; existing trees keep the collector they were made with.

**Collector ID.** The phone's identifier. Use **Copy Collector ID** to send it to the project lead so your data can be matched to you.

**GPS: Readings to average.** How many readings with accuracy better than 20 m a new tree collects before its position saves itself (about one reading a second; 20 by default).

**Tree Numbers: Next tree number.** The number the next new tree will get. If trees with that number or higher already exist, Ilex warns that new trees may repeat their numbers.

**Leaf Photos: Keep card photos.** Each leaf always keeps its own cut-out. With this on, the whole card photo is kept too, so leaves can be cut out again later with better methods, at a cost of a few megabytes per photo. Photos that couldn't be processed are always kept.

**Land Cover.** Turns the land-cover lookup on or off and sets the radius around each tree (250 m by default). Land cover comes from the USGS National Land Cover Database (NLCD 2021, 30 m cells). Looking it up sends the tree's position to the USGS land-cover service; the results are kept on the phone only. **Clear Saved Land Cover** removes them; they are looked up again when needed.

**Data.** Shortcuts to [Export Trees](exporting.html) and [Import Trees](exporting.html#importing), and the date of your last export.

**About.** The number of trees on this phone and the app version.
