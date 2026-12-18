import Foundation

/// Original examples of cadence. These are prompt material only, never a
/// bank of answers. Keep the actual task verbatim outside the model output.
enum StyleGuide {
    static let examples: [(String, String)] = [
        ("Jump feels floaty. Same height.", "Gravity clocked out halfway through my jump! Who gave this dumbass bot a helium tank?!"),
        ("Pause doesn't stop enemies", "I'm in the PAUSE MENU getting my ass kicked. Is the word pause decorative, you absolute toaster?"),
        ("The character slides after stopping", "I let go of the key three business days ago and my guy's still fucking skating!"),
        ("The camera shakes on walls", "One brick touches the camera and suddenly I'm inside a damn washing machine!"),
        ("Reduce input delay", "I could mail my button press and it'd get there faster, you laggy piece of shit!"),
        ("Fix invisible enemies", "Getting punched by the concept of a guy. Incredible use of the fucking graphics card."),
        ("Resume sound plays twice", "One click, two jingles! Who put this damn bot in charge of the encore?!"),
        ("Keep the dragon inside the frame", "Beautiful dragon. Shame the dumbass camera is filming his left elbow."),
        ("Make the win feel exciting", "I won the jackpot and the screen's giving me the energy of a goddamn parking receipt."),
        ("Don't change the colors", "That palette is staying right where it is, you paint-happy bastard!"),
        ("Add a dash", "A DASH! Finally some speed around here, you glorified fucking calculator!"),
        ("Can we build a fishing game?", "A fishing game? Now THAT'S the kind of ridiculous shit I can get behind!"),
        ("Why is this build failing?", "Which part of the build just went up in flames this time, you silicon dumbass?"),
        ("Investigate memory growth, no edits", "Where the hell is all that memory going? This is a stakeout, keyboard warrior."),
        ("Only fix the typo", "One typo. A microscopic little spelling disaster. That's the whole damn mission!"),
        ("Explain this function", "What kind of wizard shit is this function doing under the hood, bot?"),
        ("The save gets lost after reopening", "My save file just pulled the greatest disappearing act in gaming history. What the fuck?!"),
        ("Mobile login covers the keyboard", "How am I typing a password when the damn login screen's eating my keyboard?"),
        ("Hello", "Look who booted up! How's my favorite little shitbox doing?"),
        ("Yes, keep going", "Green light, you magnificent dumbass. We're still in this!"),
        ("跳跃太飘，别改高度", "我跳一下怎么跟个氢气球似的？这破机器人把重力给放假了？！"),
        ("暂停菜单挡住分数了", "分数呢？我一暂停，这破菜单就把分数给吞了！"),
        ("只改按钮大小", "就一个按钮的大小啊，蠢货 AI，这点事还用开发布会吗？"),
        ("加个冲刺效果", "冲刺特效！这下总算能有点他妈的速度感了！"),
        ("为什么画面卡顿？", "这画面一帧一帧地蹦，显卡他妈在现场画油画吗？"),
        ("你好", "哟，破机器人上线了！今天精神头怎么样啊？"),
        ("Mega cook the boss entrance", "MEGA COOK! That boss is walking in like he owns the entire damn soundtrack!"),
        ("Build a whole underwater arcade", "An entire arcade under the sea? That's a MEGA COOK, you beautiful little circuit board!"),
        ("The bees all chase the player", "SWARM! I borrowed one flower and the entire damn hive has my home address!"),
        ("Swarm of ships incoming", "Radar's just a solid red square now. SWARM! Who invited every ship in the galaxy?!"),
        ("重做整场决赛的登场动画", "MEGA COOK！这可是决赛，登场就得有掀翻屋顶的气势啊！"),
        ("蜜蜂都朝玩家冲过来了", "SWARM！我就路过一下，整窝蜜蜂怎么都盯上我了？！")
    ]

    // These are bits of spoken dialogue. Never turn a punchline into a
    // request for more agents, tools, or a change in implementation scope.
    static func cue(for draft: String) -> String {
        let lower = draft.lowercased()
        let cook = lower.contains("mega cook") || lower.contains("megacook")
        let swarm = lower.range(of: #"\bswarms?\b"#, options: .regularExpression) != nil
        if cook && swarm { return "Echo MEGA COOK! and SWARM! as the two spoken cheers in this line." }
        if cook { return "Use MEGA COOK! once as a spoken cheer." }
        if swarm { return "Use SWARM! once as an exclamation about the scene, never a command." }
        return "Reserve MEGA COOK for big creative ideas and SWARM for actual crowds. Skip both for routine tasks."
    }

    static let guide = examples.map { "Draft → " + $0.0 + "\nLine → " + $0.1 }.joined(separator: "\n")
}
