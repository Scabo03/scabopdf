//
//  AcidPalette.swift
//  ScaboCore
//
//  La tavolozza dell'atmosfera ACIDO (decisione 48 del maintainer; terza tappa, 22 dicembre 2026; SPECS § A.2): verde petrolio, giada, verde
//  acqua, verde acido e lime. Le cinque famiglie di sfondo sono quelle di ogni atmosfera (`PaletteFamily`): la crema resta crema, il nero resta
//  nero.
//
//  ── Il verde acido senza abbaglio ─────────────────────────────────────────────────────────────────────────────────────────
//
//  Il verde acido e il lime sono i colori più luminosi che l'occhio conosca: su una pagina scura abbagliano, su una pagina chiara spariscono.
//  Perciò, come per l'oro dell'Ambra:
//   - sulle pagine scure i tasti sono di una giada piena, e il lime ne colora solo l'angolo che sfuma: la loro luminanza non supera quella dei
//     tasti dell'Elettrico (`AtmosphereTests`), la scritta sopra è quasi nera, e il testo è un bianco appena verde, più riposante di un bianco
//     freddo. Anche l'accento (i simboli, il contorno dei pulsanti «Solo contorno», le scritte che agiscono) non è più luminoso di quello
//     dell'Elettrico (prima passata di revisione);
//   - sulle pagine chiare tasti e accenti sono d'un verde bosco scuro con la scritta bianca. Il lime vive solo nelle decorazioni, che non portano
//     informazioni e non stanno mai sotto una scritta.
//  I colori dei ruoli della lettura vengono dal banco del giro (`strumenti/ruoli_acido.py`): la più piccola distanza fra due ruoli, con la vista
//  normale e con le tre dicromie, è almeno 10,7.
//

import Foundation

extension AtmospherePalettes {

    /// I toni delle decorazioni, nell'ordine: petrolio, giada, verde acqua, verde acido, lime, luce.
    static func acido(_ family: PaletteFamily) -> InterfacePalette {
        switch family {
        case .night:
            return InterfacePalette(
                page: "#06151A", card: "#0E2228", raised: "#163238", separator: "#2C4A4A", controlBorder: "#58B898",
                text: "#E4F2EA", textSecondary: "#A6C2B6", accent: "#86D46A",
                fill: "#22B887", fillHighlight: "#A8E86A", onFill: "#021A12", focus: "#FFFFFF",
                sparks: ["#0B4A48", "#1E9C78", "#2FD3C9", "#7DE23C", "#C8F24A", "#F2FFD9"],
                thread: ["#1E9C78", "#7DE23C", "#F2FFD9"])
        case .black:
            return InterfacePalette(
                page: "#000000", card: "#0A1614", raised: "#13221F", separator: "#4E6E62", controlBorder: "#8FD6B5",
                text: "#E9F5EE", textSecondary: "#CBE3D7", accent: "#94DC7E",
                fill: "#36CB98", fillHighlight: "#B4F07A", onFill: "#001108", focus: "#FFFFFF",
                sparks: ["#0A4440", "#1C9E79", "#33D8CE", "#84E83E", "#D0F650", "#F5FFE0"],
                thread: ["#1C9E79", "#84E83E", "#F5FFE0"])
        case .mist:
            return InterfacePalette(
                page: "#F2F7F4", card: "#FCFEFD", raised: "#E1ECE6", separator: "#C3D6CC", controlBorder: "#2F7A5E",
                text: "#0E1F19", textSecondary: "#41564D", accent: "#0B6B45",
                fill: "#0A6642", fillHighlight: "#13804F", onFill: "#FFFFFF", focus: "#0E1F19",
                sparks: ["#0F4F4A", "#16926C", "#14AFA5", "#5FBF1E", "#A6D82A", "#EFFFD0"],
                thread: ["#16926C", "#5FBF1E", "#0A6642"])
        case .cream:
            return InterfacePalette(
                page: "#F5F2EB", card: "#FBF9F4", raised: "#E8E7DA", separator: "#D0CFBE", controlBorder: "#4E6E4A",
                text: "#1A2018", textSecondary: "#4B5446", accent: "#2E5E1C",
                fill: "#2F6420", fillHighlight: "#427C2A", onFill: "#FFFFFF", focus: "#1A2018",
                sparks: ["#2F5C55", "#3F8F6E", "#4AA69A", "#7AB23A", "#B5CF54", "#F7FBE4"],
                thread: ["#3F8F6E", "#7AB23A", "#2F6420"])
        case .calm:
            return InterfacePalette(
                page: "#11171A", card: "#1A2226", raised: "#232E31", separator: "#3A4744", controlBorder: "#7FA595",
                text: "#D8E2DC", textSecondary: "#A4B3AC", accent: "#9ECAA5",
                fill: "#84BB9D", fillHighlight: "#A9D4B8", onFill: "#0D1612", focus: "#F3F8F5",
                sparks: ["#24423F", "#3F7564", "#5A9E98", "#86AE62", "#B5C987", "#E6EEDC"],
                thread: ["#3F7564", "#86AE62", "#E6EEDC"])
        }
    }

    static func acidoInks(_ family: PaletteFamily) -> Inks {
        switch family {
        case .night: return Inks(soft: "#B9CCC2", balanced: "#E4F2EA", maximum: "#FFFFFF", reinforcedSecondary: "#D2E6DC")
        case .black: return Inks(soft: "#C2D3CA", balanced: "#E9F5EE", maximum: "#FFFFFF", reinforcedSecondary: "#DDEFE5")
        case .mist: return Inks(soft: "#334A41", balanced: "#0E1F19", maximum: "#000000", reinforcedSecondary: "#2A3D35")
        case .cream: return Inks(soft: "#3E473B", balanced: "#1A2018", maximum: "#000000", reinforcedSecondary: "#343C30")
        case .calm: return Inks(soft: "#B3BFB8", balanced: "#D8E2DC", maximum: "#F3F8F5", reinforcedSecondary: "#D8E2DC")
        }
    }

    /// Titoli verde acido (verde bosco sui chiari), rimandi blu, modifiche vermiglio, procedura oro, note viola.
    static func acidoRoles(_ family: PaletteFamily) -> Roles {
        switch family {
        case .night: return Roles(heading: "#A8E9A5", link: "#6890E6", warning: "#F06763", procedural: "#FAB222", note: "#DEBAE8")
        case .black: return Roles(heading: "#A7E8A5", link: "#7A9FFF", warning: "#F98153", procedural: "#F7DB4A", note: "#E0A1C8")
        case .mist: return Roles(heading: "#1A6B40", link: "#0D4ED0", warning: "#B91C04", procedural: "#4B2606", note: "#86206F")
        case .cream: return Roles(heading: "#1A6741", link: "#044DD2", warning: "#7B1419", procedural: "#854D05", note: "#702060")
        case .calm: return Roles(heading: "#57C653", link: "#7A8FE3", warning: "#BD8680", procedural: "#D5CFAE", note: "#EFB4EA")
        }
    }
}
