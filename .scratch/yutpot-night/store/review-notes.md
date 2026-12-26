# Notes for App Review (draft)

YutToss (윷팟 in Korean) is a yutnori game. It needs no account and no network.

**Trying it without AirPods.** Every throw can be made by shaking the iPhone or with the "Throw" button. All features are available that way.

**Throwing AirPods is optional.** It is chosen under "How to Throw". The guide there asks people to toss them gently, from a hand's length above a pillow or blanket. Height and force are never measured for a score, shown or rewarded, and a harder throw does not change the odds.

**Why the guide mentions a system setting.** With Automatic Ear Detection on, AirPods stop sending motion data once they leave the ears. The guide explains how to turn it off and is only shown to people who choose AirPods. The game works fully without it.

**Motion data** comes from CMHeadphoneMotionManager and the iPhone's motion sensors. It is used at once to start a throw, is not stored and does not leave the device.

**Audio while AirPods are used.** The app plays sound to the AirPods during the game, because motion data only arrives while they are the audio route. It stops when the game is left.

**Usage data** is sent to Google Analytics for Firebase only after the person chooses "Send" in the question at the first start. It can be changed under Settings. It is not used for tracking, there are no ads, and the IDFA and IDFV are not collected.

**Notifications** are offered once, after the first finished game, or can be turned on under Settings. The text says that they include news about holidays and new books. Each kind can be turned off there.

**Yut Fortune** shows short sayings from a Korean book of the Joseon era and is labelled as being for fun.

**The juryeonggu** is a historical drinking-party die. The app describes its history and uses new forfeits without alcohol.
