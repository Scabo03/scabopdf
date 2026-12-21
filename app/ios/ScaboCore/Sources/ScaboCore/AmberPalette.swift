//
//  AmberPalette.swift
//  ScaboCore
//
//  La tavolozza dell'atmosfera AMBRA (decisione 49 del maintainer, 21 dicembre 2026; SPECS § A.2): blu, oro e arancio. Le cinque famiglie di
//  sfondo sono quelle di ogni atmosfera (`PaletteFamily`): la crema resta crema, il nero resta nero.
//
//  ── Oro e arancio senza abbaglio ─────────────────────────────────────────────────────────────────────────────────────────
//
//  L'oro è chiaro per natura: su una pagina scura può abbagliare, su una pagina chiara può sparire. Perciò:
//   - sulle pagine scure i tasti sono di un'ambra piena, mai di un giallo: la loro luminanza non supera quella dei tasti dell'Elettrico
//     (`AtmosphereTests`), la scritta sopra è quasi nera, e il testo è avorio, più riposante di un bianco freddo;
//   - sulle pagine chiare tasti e accenti sono di un'ambra bruciata con la scritta bianca. L'oro chiaro vive solo nelle decorazioni,
//     che non portano informazioni e non stanno mai sotto una scritta.
//

import Foundation

extension AtmospherePalettes {

    /// I toni delle decorazioni, nell'ordine: blu profondo, blu reale, celeste, arancio, oro, luce.
    static func ambra(_ family: PaletteFamily) -> InterfacePalette {
        switch family {
        case .night:
            return InterfacePalette(
                page: "#0C1122", card: "#182038", raised: "#242D49", separator: "#4A4A5C", controlBorder: "#B0935C",
                text: "#F4ECDD", textSecondary: "#C9BC9F", accent: "#FFC45A",
                fill: "#E39D2C", fillHighlight: "#FFCB6B", onFill: "#1A0F00", focus: "#FFFFFF",
                sparks: ["#1B2C96", "#2E5FEE", "#6DBDFB", "#D8600F", "#EFA92B", "#FFEFCB"],
                thread: ["#2E5FEE", "#EFA92B", "#FFEFCB"])
        case .black:
            return InterfacePalette(
                page: "#000000", card: "#12131C", raised: "#20222F", separator: "#6E6049", controlBorder: "#D9B979",
                text: "#FFF7E8", textSecondary: "#E2D3B4", accent: "#FFD079",
                fill: "#ECAC42", fillHighlight: "#FFD98C", onFill: "#140B00", focus: "#FFFFFF",
                sparks: ["#16267F", "#2B5CF0", "#74C4FF", "#DE680F", "#F5B53A", "#FFF3DA"],
                thread: ["#2B5CF0", "#F5B53A", "#FFF3DA"])
        case .mist:
            return InterfacePalette(
                page: "#F5F8FE", card: "#FDFEFF", raised: "#E6EBF7", separator: "#CBD2E4", controlBorder: "#8A5E26",
                text: "#1B1730", textSecondary: "#514A63", accent: "#8A4100",
                fill: "#8F4200", fillHighlight: "#AF580C", onFill: "#FFFFFF", focus: "#1B1730",
                sparks: ["#20357F", "#2F61DC", "#6FAEF0", "#D26514", "#EDA52B", "#FFF4DC"],
                thread: ["#2F61DC", "#D98A1E", "#8F4200"])
        case .cream:
            return InterfacePalette(
                page: "#F5F2EB", card: "#FBF9F4", raised: "#ECE4D4", separator: "#D8CDB8", controlBorder: "#7B6034",
                text: "#231B12", textSecondary: "#574A3A", accent: "#843F06",
                fill: "#8C450B", fillHighlight: "#A85A18", onFill: "#FFFFFF", focus: "#231B12",
                sparks: ["#35467E", "#4C71C6", "#8DB4DC", "#C2692A", "#DDA448", "#FFF6E2"],
                thread: ["#4C71C6", "#CF9236", "#8C450B"])
        case .calm:
            return InterfacePalette(
                page: "#15151B", card: "#1F1F27", raised: "#2B2A33", separator: "#45413F", controlBorder: "#94836A",
                text: "#E0D9CD", textSecondary: "#AEA494", accent: "#DDBE8C",
                fill: "#D2B07A", fillHighlight: "#E4CBA0", onFill: "#17110A", focus: "#F8F3EA",
                sparks: ["#2A335C", "#465F9E", "#87A6C8", "#9A5F35", "#C49A58", "#EEE2CB"],
                thread: ["#465F9E", "#C49A58", "#EEE2CB"])
        }
    }

    static func ambraInks(_ family: PaletteFamily) -> Inks {
        switch family {
        case .night: return Inks(soft: "#CFC5B2", balanced: "#F4ECDD", maximum: "#FFFFFF", reinforcedSecondary: "#EADFC8")
        case .black: return Inks(soft: "#DDD2BE", balanced: "#FFF7E8", maximum: "#FFFFFF", reinforcedSecondary: "#F0E4CB")
        case .mist: return Inks(soft: "#3F3A55", balanced: "#1B1730", maximum: "#000000", reinforcedSecondary: "#332D48")
        case .cream: return Inks(soft: "#473B2D", balanced: "#231B12", maximum: "#000000", reinforcedSecondary: "#382D20")
        case .calm: return Inks(soft: "#C0B8AA", balanced: "#E0D9CD", maximum: "#F8F3EA", reinforcedSecondary: "#E0D9CD")
        }
    }

    /// Titoli oro (ambra bruciata sui chiari), rimandi blu, modifiche vermiglio, procedura verde acqua, note viola.
    static func ambraRoles(_ family: PaletteFamily) -> Roles {
        switch family {
        case .night: return Roles(heading: "#FFD978", link: "#6C93FF", warning: "#F76130", procedural: "#7ED1AD", note: "#EBA2D5")
        case .black: return Roles(heading: "#FDE172", link: "#7B9EFF", warning: "#F88369", procedural: "#ABE5CC", note: "#E6A8D3")
        case .mist: return Roles(heading: "#925002", link: "#064AD0", warning: "#7A0F1C", procedural: "#08654B", note: "#702963")
        case .cream: return Roles(heading: "#8F4F04", link: "#0A50CC", warning: "#7A0F1C", procedural: "#0A644A", note: "#702965")
        case .calm: return Roles(heading: "#D8C166", link: "#B4C9E4", warning: "#DE726B", procedural: "#64D8B7", note: "#CA74DC")
        }
    }
}
