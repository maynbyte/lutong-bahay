# Android acceptance checklist

The Flutter suite simulates Android platform calls. Run this additional check on a physical phone when evaluating a build.

1. Install the app on a supported phone. Turn airplane mode on, force stop and reopen it. Confirm Home shows Chicken Adobo and that images still load.
2. Search for squid ink and then filter by Cavite. Clear search to see the three Cavite dishes. Open a recipe, increase the yield and check one ingredient.
3. Open the cooking view, move between steps and let a one-minute timer expire in the foreground. Exit the cooking view.
4. Save a favorite. Add a personal recipe under a new cuisine with a photo. Edit a step, exit and relaunch. Check the photo, step, cuisine and favorite.
5. Export a backup to a private folder on the device. Remove the personal entry. Restore the backup, then confirm the picture and favorite are present. An invalid file must leave existing data intact.
6. Install a newer APK with the same certificate and a greater version code without uninstalling the app. Check the personal collection again.

Test builds can use different signing keys. Before moving to a differently signed release, export a backup and confirm it exists outside the app directory. Uninstalling deletes local records.
