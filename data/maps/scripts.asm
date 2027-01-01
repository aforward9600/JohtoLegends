; Map scripts, text and events. Each map has a section of its own, which
; the linker places in any bank with room; maps whose files use each
; other's labels (near script pointers) share one section, so they stay in
; one bank (tests/emulator/test_map_sections.py checks this).

SECTION "Map Scripts: GoldenrodGym", ROMX
INCLUDE "maps/GoldenrodGym.asm"

SECTION "Map Scripts: GoldenrodHappinessRater", ROMX
INCLUDE "maps/GoldenrodHappinessRater.asm"

SECTION "Map Scripts: GoldenrodNameRater", ROMX
INCLUDE "maps/GoldenrodNameRater.asm"

SECTION "Map Scripts: GoldenrodDeptStore1F", ROMX
INCLUDE "maps/GoldenrodDeptStore1F.asm"

SECTION "Map Scripts: GoldenrodDeptStore2F", ROMX
INCLUDE "maps/GoldenrodDeptStore2F.asm"

SECTION "Map Scripts: GoldenrodDeptStore3F", ROMX
INCLUDE "maps/GoldenrodDeptStore3F.asm"

SECTION "Map Scripts: GoldenrodDeptStore4F", ROMX
INCLUDE "maps/GoldenrodDeptStore4F.asm"

SECTION "Map Scripts: GoldenrodDeptStore5F", ROMX
INCLUDE "maps/GoldenrodDeptStore5F.asm"

SECTION "Map Scripts: GoldenrodDeptStore6F", ROMX
INCLUDE "maps/GoldenrodDeptStore6F.asm"

SECTION "Map Scripts: GoldenrodDeptStoreElevator", ROMX
INCLUDE "maps/GoldenrodDeptStoreElevator.asm"

SECTION "Map Scripts: GoldenrodDeptStoreRoof", ROMX
INCLUDE "maps/GoldenrodDeptStoreRoof.asm"

SECTION "Map Scripts: GoldenrodGameCorner", ROMX
INCLUDE "maps/GoldenrodGameCorner.asm"

SECTION "Map Scripts: GoldenrodPPSpeechHouse", ROMX
INCLUDE "maps/GoldenrodPPSpeechHouse.asm"

SECTION "Map Scripts: RuinsOfAlphOutside", ROMX
INCLUDE "maps/RuinsOfAlphOutside.asm"

SECTION "Map Scripts: RuinsOfAlphHoOhChamber", ROMX
INCLUDE "maps/RuinsOfAlphHoOhChamber.asm"

SECTION "Map Scripts: RuinsOfAlphKabutoChamber", ROMX
INCLUDE "maps/RuinsOfAlphKabutoChamber.asm"
INCLUDE "maps/RuinsOfAlphResearchCenter.asm"

SECTION "Map Scripts: RuinsOfAlphOmanyteChamber", ROMX
INCLUDE "maps/RuinsOfAlphOmanyteChamber.asm"

SECTION "Map Scripts: RuinsOfAlphAerodactylChamber", ROMX
INCLUDE "maps/RuinsOfAlphAerodactylChamber.asm"

SECTION "Map Scripts: RuinsOfAlphInnerChamber", ROMX
INCLUDE "maps/RuinsOfAlphInnerChamber.asm"

SECTION "Map Scripts: RuinsOfAlphHoOhItemRoom", ROMX
INCLUDE "maps/RuinsOfAlphHoOhItemRoom.asm"

SECTION "Map Scripts: RuinsOfAlphKabutoItemRoom", ROMX
INCLUDE "maps/RuinsOfAlphKabutoItemRoom.asm"

SECTION "Map Scripts: RuinsOfAlphOmanyteItemRoom", ROMX
INCLUDE "maps/RuinsOfAlphOmanyteItemRoom.asm"

SECTION "Map Scripts: RuinsOfAlphAerodactylItemRoom", ROMX
INCLUDE "maps/RuinsOfAlphAerodactylItemRoom.asm"

SECTION "Map Scripts: RuinsOfAlphHoOhWordRoom", ROMX
INCLUDE "maps/RuinsOfAlphHoOhWordRoom.asm"

SECTION "Map Scripts: RuinsOfAlphKabutoWordRoom", ROMX
INCLUDE "maps/RuinsOfAlphKabutoWordRoom.asm"

SECTION "Map Scripts: RuinsOfAlphOmanyteWordRoom", ROMX
INCLUDE "maps/RuinsOfAlphOmanyteWordRoom.asm"

SECTION "Map Scripts: RuinsOfAlphAerodactylWordRoom", ROMX
INCLUDE "maps/RuinsOfAlphAerodactylWordRoom.asm"

SECTION "Map Scripts: UnionCave1F", ROMX
INCLUDE "maps/UnionCave1F.asm"

SECTION "Map Scripts: UnionCaveB1F", ROMX
INCLUDE "maps/UnionCaveB1F.asm"

SECTION "Map Scripts: UnionCaveB2F", ROMX
INCLUDE "maps/UnionCaveB2F.asm"

SECTION "Map Scripts: OlivineLighthouse1F", ROMX
INCLUDE "maps/OlivineLighthouse1F.asm"

SECTION "Map Scripts: OlivineLighthouse2F", ROMX
INCLUDE "maps/OlivineLighthouse2F.asm"

SECTION "Map Scripts: OlivineLighthouse3F", ROMX
INCLUDE "maps/OlivineLighthouse3F.asm"

SECTION "Map Scripts: OlivineLighthouse4F", ROMX
INCLUDE "maps/OlivineLighthouse4F.asm"

SECTION "Map Scripts: NationalPark", ROMX
INCLUDE "maps/NationalPark.asm"
INCLUDE "maps/NationalParkBugContest.asm"

SECTION "Map Scripts: RadioTower1F", ROMX
INCLUDE "maps/RadioTower1F.asm"

SECTION "Map Scripts: RadioTower2F", ROMX
INCLUDE "maps/RadioTower2F.asm"

SECTION "Map Scripts: RadioTower3F", ROMX
INCLUDE "maps/RadioTower3F.asm"

SECTION "Map Scripts: RadioTower4F", ROMX
INCLUDE "maps/RadioTower4F.asm"

SECTION "Map Scripts: IlexForest", ROMX
INCLUDE "maps/IlexForest.asm"

SECTION "Map Scripts: RadioTower5F", ROMX
INCLUDE "maps/RadioTower5F.asm"

SECTION "Map Scripts: OlivineLighthouse5F", ROMX
INCLUDE "maps/OlivineLighthouse5F.asm"

SECTION "Map Scripts: GoldenrodPokecenter1F", ROMX
INCLUDE "maps/GoldenrodPokecenter1F.asm"

SECTION "Map Scripts: IlexForestAzaleaGate", ROMX
INCLUDE "maps/IlexForestAzaleaGate.asm"

SECTION "Map Scripts: Route34IlexForestGate", ROMX
INCLUDE "maps/Route34IlexForestGate.asm"

SECTION "Map Scripts: DayCare", ROMX
INCLUDE "maps/DayCare.asm"

SECTION "Map Scripts: BillsFamilysHouse", ROMX
INCLUDE "maps/BillsFamilysHouse.asm"

SECTION "Map Scripts: SelphysHouse", ROMX
INCLUDE "maps/SelphysHouse.asm"

SECTION "Map Scripts: LostCaveEntrance", ROMX
INCLUDE "maps/LostCaveEntrance.asm"

SECTION "Map Scripts: LostCaveRoom1", ROMX
INCLUDE "maps/LostCaveRoom1.asm"

SECTION "Map Scripts: LostCaveRoom2", ROMX
INCLUDE "maps/LostCaveRoom2.asm"

SECTION "Map Scripts: LostCaveRoom3", ROMX
INCLUDE "maps/LostCaveRoom3.asm"

SECTION "Map Scripts: LostCaveRoom4", ROMX
INCLUDE "maps/LostCaveRoom4.asm"

SECTION "Map Scripts: LostCaveRoom5", ROMX
INCLUDE "maps/LostCaveRoom5.asm"

SECTION "Map Scripts: LostCaveRoom6", ROMX
INCLUDE "maps/LostCaveRoom6.asm"

SECTION "Map Scripts: LostCaveRoom7", ROMX
INCLUDE "maps/LostCaveRoom7.asm"

SECTION "Map Scripts: LostCaveRoom8", ROMX
INCLUDE "maps/LostCaveRoom8.asm"

SECTION "Map Scripts: LostCaveRoom9", ROMX
INCLUDE "maps/LostCaveRoom9.asm"

SECTION "Map Scripts: LostCaveRegieleki", ROMX
INCLUDE "maps/LostCaveRegieleki.asm"

SECTION "Map Scripts: Route11", ROMX
INCLUDE "maps/Route11.asm"

SECTION "Map Scripts: VioletMart", ROMX
INCLUDE "maps/VioletMart.asm"

SECTION "Map Scripts: VioletGym", ROMX
INCLUDE "maps/VioletGym.asm"

SECTION "Map Scripts: EarlsPokemonAcademy", ROMX
INCLUDE "maps/EarlsPokemonAcademy.asm"

SECTION "Map Scripts: VioletNicknameSpeechHouse", ROMX
INCLUDE "maps/VioletNicknameSpeechHouse.asm"

SECTION "Map Scripts: VioletPokecenter1F", ROMX
INCLUDE "maps/VioletPokecenter1F.asm"

SECTION "Map Scripts: VioletKylesHouse", ROMX
INCLUDE "maps/VioletKylesHouse.asm"

SECTION "Map Scripts: Route32RuinsOfAlphGate", ROMX
INCLUDE "maps/Route32RuinsOfAlphGate.asm"

SECTION "Map Scripts: Route32Pokecenter1F", ROMX
INCLUDE "maps/Route32Pokecenter1F.asm"

SECTION "Map Scripts: Route35GoldenrodGate", ROMX
INCLUDE "maps/Route35GoldenrodGate.asm"

SECTION "Map Scripts: Route35NationalParkGate", ROMX
INCLUDE "maps/Route35NationalParkGate.asm"
INCLUDE "maps/Route36NationalParkGate.asm"

SECTION "Map Scripts: Route36RuinsOfAlphGate", ROMX
INCLUDE "maps/Route36RuinsOfAlphGate.asm"

SECTION "Map Scripts: SixIsland", ROMX
INCLUDE "maps/SixIsland.asm"

SECTION "Map Scripts: SixIslandPokecenter", ROMX
INCLUDE "maps/SixIslandPokecenter.asm"

SECTION "Map Scripts: WaterPath", ROMX
INCLUDE "maps/WaterPath.asm"

SECTION "Map Scripts: GreenPath", ROMX
INCLUDE "maps/GreenPath.asm"

SECTION "Map Scripts: OutcastIsland", ROMX
INCLUDE "maps/OutcastIsland.asm"

SECTION "Map Scripts: RuinValley", ROMX
INCLUDE "maps/RuinValley.asm"

SECTION "Map Scripts: RegidragoPuzzleChamber", ROMX
INCLUDE "maps/RegidragoPuzzleChamber.asm"

SECTION "Map Scripts: RegidragoChamber", ROMX
INCLUDE "maps/RegidragoChamber.asm"

SECTION "Map Scripts: Route8", ROMX
INCLUDE "maps/Route8.asm"

SECTION "Map Scripts: MahoganyMart1F", ROMX
INCLUDE "maps/MahoganyMart1F.asm"

SECTION "Map Scripts: TeamRocketBaseB1F", ROMX
INCLUDE "maps/TeamRocketBaseB1F.asm"
INCLUDE "maps/TeamRocketBaseB2F.asm"
INCLUDE "maps/TeamRocketBaseB3F.asm"

SECTION "Map Scripts: LakeOfRage", ROMX
INCLUDE "maps/LakeOfRage.asm"

SECTION "Map Scripts: CeladonDeptStore1F", ROMX
INCLUDE "maps/CeladonDeptStore1F.asm"
INCLUDE "maps/CeladonDeptStore6F.asm"

SECTION "Map Scripts: CeladonDeptStore2F", ROMX
INCLUDE "maps/CeladonDeptStore2F.asm"

SECTION "Map Scripts: CeladonDeptStore3F", ROMX
INCLUDE "maps/CeladonDeptStore3F.asm"

SECTION "Map Scripts: CeladonDeptStore4F", ROMX
INCLUDE "maps/CeladonDeptStore4F.asm"

SECTION "Map Scripts: CeladonDeptStore5F", ROMX
INCLUDE "maps/CeladonDeptStore5F.asm"

SECTION "Map Scripts: CeladonDeptStoreElevator", ROMX
INCLUDE "maps/CeladonDeptStoreElevator.asm"

SECTION "Map Scripts: CeladonMansion1F", ROMX
INCLUDE "maps/CeladonMansion1F.asm"

SECTION "Map Scripts: CeladonMansion2F", ROMX
INCLUDE "maps/CeladonMansion2F.asm"

SECTION "Map Scripts: CeladonMansion3F", ROMX
INCLUDE "maps/CeladonMansion3F.asm"

SECTION "Map Scripts: CeladonMansionRoof", ROMX
INCLUDE "maps/CeladonMansionRoof.asm"

SECTION "Map Scripts: CeladonMansionRoofHouse", ROMX
INCLUDE "maps/CeladonMansionRoofHouse.asm"

SECTION "Map Scripts: CeladonPokecenter1F", ROMX
INCLUDE "maps/CeladonPokecenter1F.asm"

SECTION "Map Scripts: CeladonGym", ROMX
INCLUDE "maps/CeladonGym.asm"

SECTION "Map Scripts: CeladonCafe", ROMX
INCLUDE "maps/CeladonCafe.asm"

SECTION "Map Scripts: DiglettsCave", ROMX
INCLUDE "maps/DiglettsCave.asm"

SECTION "Map Scripts: MountMoon", ROMX
INCLUDE "maps/MountMoon.asm"

SECTION "Map Scripts: UndergroundPath", ROMX
INCLUDE "maps/UndergroundPath.asm"

SECTION "Map Scripts: RockTunnel1F", ROMX
INCLUDE "maps/RockTunnel1F.asm"

SECTION "Map Scripts: RockTunnelB1F", ROMX
INCLUDE "maps/RockTunnelB1F.asm"

SECTION "Map Scripts: VictoryRoad", ROMX
INCLUDE "maps/VictoryRoad.asm"

SECTION "Map Scripts: OlivinePort", ROMX
INCLUDE "maps/OlivinePort.asm"

SECTION "Map Scripts: OlivinePortPassage", ROMX
INCLUDE "maps/OlivinePortPassage.asm"

SECTION "Map Scripts: VermilionPortPassage", ROMX
INCLUDE "maps/VermilionPortPassage.asm"

SECTION "Map Scripts: MountMoonSquare", ROMX
INCLUDE "maps/MountMoonSquare.asm"

SECTION "Map Scripts: MountMoonGiftShop", ROMX
INCLUDE "maps/MountMoonGiftShop.asm"

SECTION "Map Scripts: TinTowerRoof", ROMX
INCLUDE "maps/TinTowerRoof.asm"

SECTION "Map Scripts: Route17Route18Gate", ROMX
INCLUDE "maps/Route17Route18Gate.asm"

SECTION "Map Scripts: Route7SaffronGate", ROMX
INCLUDE "maps/Route7SaffronGate.asm"

SECTION "Map Scripts: Route16FuchsiaSpeechHouse", ROMX
INCLUDE "maps/Route16FuchsiaSpeechHouse.asm"

SECTION "Map Scripts: Route16Gate", ROMX
INCLUDE "maps/Route16Gate.asm"

SECTION "Map Scripts: Route34", ROMX
INCLUDE "maps/Route34.asm"

SECTION "Map Scripts: ElmsLab", ROMX
INCLUDE "maps/ElmsLab.asm"

SECTION "Map Scripts: PlayersHouse1F", ROMX
INCLUDE "maps/PlayersHouse1F.asm"

SECTION "Map Scripts: PlayersHouse2F", ROMX
INCLUDE "maps/PlayersHouse2F.asm"

SECTION "Map Scripts: PlayersNeighborsHouse", ROMX
INCLUDE "maps/PlayersNeighborsHouse.asm"

SECTION "Map Scripts: ElmsHouse", ROMX
INCLUDE "maps/ElmsHouse.asm"

SECTION "Map Scripts: Route26HealHouse", ROMX
INCLUDE "maps/Route26HealHouse.asm"

SECTION "Map Scripts: DayOfWeekSiblingsHouse", ROMX
INCLUDE "maps/DayOfWeekSiblingsHouse.asm"

SECTION "Map Scripts: Route29Route46Gate", ROMX
INCLUDE "maps/Route29Route46Gate.asm"

SECTION "Map Scripts: VictoryRoadGate", ROMX
INCLUDE "maps/VictoryRoadGate.asm"

SECTION "Map Scripts: Route22", ROMX
INCLUDE "maps/Route22.asm"

SECTION "Map Scripts: GoldenrodDeptStoreB1F", ROMX
INCLUDE "maps/GoldenrodDeptStoreB1F.asm"

SECTION "Map Scripts: MountMortar1FOutside", ROMX
INCLUDE "maps/MountMortar1FOutside.asm"

SECTION "Map Scripts: MountMortar1FInside", ROMX
INCLUDE "maps/MountMortar1FInside.asm"

SECTION "Map Scripts: MountMortar2FInside", ROMX
INCLUDE "maps/MountMortar2FInside.asm"

SECTION "Map Scripts: MountMortarB1F", ROMX
INCLUDE "maps/MountMortarB1F.asm"

SECTION "Map Scripts: IcePath1F", ROMX
INCLUDE "maps/IcePath1F.asm"

SECTION "Map Scripts: IcePathB1F", ROMX
INCLUDE "maps/IcePathB1F.asm"

SECTION "Map Scripts: IcePathB2FMahoganySide", ROMX
INCLUDE "maps/IcePathB2FMahoganySide.asm"

SECTION "Map Scripts: IcePathB2FBlackthornSide", ROMX
INCLUDE "maps/IcePathB2FBlackthornSide.asm"

SECTION "Map Scripts: IcePathB3F", ROMX
INCLUDE "maps/IcePathB3F.asm"

SECTION "Map Scripts: LavenderPokecenter1F", ROMX
INCLUDE "maps/LavenderPokecenter1F.asm"

SECTION "Map Scripts: MrFujisHouse", ROMX
INCLUDE "maps/MrFujisHouse.asm"

SECTION "Map Scripts: LavenderSpeechHouse", ROMX
INCLUDE "maps/LavenderSpeechHouse.asm"

SECTION "Map Scripts: LavenderNameRater", ROMX
INCLUDE "maps/LavenderNameRater.asm"

SECTION "Map Scripts: LavenderMart", ROMX
INCLUDE "maps/LavenderMart.asm"

SECTION "Map Scripts: LavRadioTower1F", ROMX
INCLUDE "maps/LavRadioTower1F.asm"

SECTION "Map Scripts: Route8SaffronGate", ROMX
INCLUDE "maps/Route8SaffronGate.asm"

SECTION "Map Scripts: EcruteakTinTowerEntrance", ROMX
INCLUDE "maps/EcruteakTinTowerEntrance.asm"

SECTION "Map Scripts: WiseTriosRoom", ROMX
INCLUDE "maps/WiseTriosRoom.asm"

SECTION "Map Scripts: EcruteakPokecenter1F", ROMX
INCLUDE "maps/EcruteakPokecenter1F.asm"

SECTION "Map Scripts: EcruteakLugiaSpeechHouse", ROMX
INCLUDE "maps/EcruteakLugiaSpeechHouse.asm"

SECTION "Map Scripts: DanceTheatre", ROMX
INCLUDE "maps/DanceTheatre.asm"

SECTION "Map Scripts: EcruteakMart", ROMX
INCLUDE "maps/EcruteakMart.asm"

SECTION "Map Scripts: EcruteakGym", ROMX
INCLUDE "maps/EcruteakGym.asm"

SECTION "Map Scripts: EcruteakItemfinderHouse", ROMX
INCLUDE "maps/EcruteakItemfinderHouse.asm"

SECTION "Map Scripts: OlivinePokecenter1F", ROMX
INCLUDE "maps/OlivinePokecenter1F.asm"

SECTION "Map Scripts: OlivineTimsHouse", ROMX
INCLUDE "maps/OlivineTimsHouse.asm"

SECTION "Map Scripts: OlivinePunishmentSpeechHouse", ROMX
INCLUDE "maps/OlivinePunishmentSpeechHouse.asm"

SECTION "Map Scripts: OlivineGoodRodHouse", ROMX
INCLUDE "maps/OlivineGoodRodHouse.asm"

SECTION "Map Scripts: OlivineCafe", ROMX
INCLUDE "maps/OlivineCafe.asm"

SECTION "Map Scripts: OlivineMart", ROMX
INCLUDE "maps/OlivineMart.asm"

SECTION "Map Scripts: Route38EcruteakGate", ROMX
INCLUDE "maps/Route38EcruteakGate.asm"

SECTION "Map Scripts: Route39Barn", ROMX
INCLUDE "maps/Route39Barn.asm"

SECTION "Map Scripts: Route39Farmhouse", ROMX
INCLUDE "maps/Route39Farmhouse.asm"

SECTION "Map Scripts: ManiasHouse", ROMX
INCLUDE "maps/ManiasHouse.asm"

SECTION "Map Scripts: CianwoodGym", ROMX
INCLUDE "maps/CianwoodGym.asm"

SECTION "Map Scripts: CianwoodPokecenter1F", ROMX
INCLUDE "maps/CianwoodPokecenter1F.asm"

SECTION "Map Scripts: CianwoodPharmacy", ROMX
INCLUDE "maps/CianwoodPharmacy.asm"

SECTION "Map Scripts: CianwoodPhotoStudio", ROMX
INCLUDE "maps/CianwoodPhotoStudio.asm"

SECTION "Map Scripts: CianwoodLugiaSpeechHouse", ROMX
INCLUDE "maps/CianwoodLugiaSpeechHouse.asm"

SECTION "Map Scripts: ViridianNicknameSpeechHouse", ROMX
INCLUDE "maps/ViridianNicknameSpeechHouse.asm"

SECTION "Map Scripts: IndigoPlateauPokecenter1F", ROMX
INCLUDE "maps/IndigoPlateauPokecenter1F.asm"

SECTION "Map Scripts: WillsRoom", ROMX
INCLUDE "maps/WillsRoom.asm"

SECTION "Map Scripts: KogasRoom", ROMX
INCLUDE "maps/KogasRoom.asm"

SECTION "Map Scripts: BrunosRoom", ROMX
INCLUDE "maps/BrunosRoom.asm"

SECTION "Map Scripts: KarensRoom", ROMX
INCLUDE "maps/KarensRoom.asm"

SECTION "Map Scripts: LancesRoom", ROMX
INCLUDE "maps/LancesRoom.asm"

SECTION "Map Scripts: HallOfFame", ROMX
INCLUDE "maps/HallOfFame.asm"

SECTION "Map Scripts: CeruleanCity", ROMX
INCLUDE "maps/CeruleanCity.asm"

SECTION "Map Scripts: SproutTower1F", ROMX
INCLUDE "maps/SproutTower1F.asm"

SECTION "Map Scripts: SproutTower2F", ROMX
INCLUDE "maps/SproutTower2F.asm"

SECTION "Map Scripts: SproutTower3F", ROMX
INCLUDE "maps/SproutTower3F.asm"

SECTION "Map Scripts: TinTower1F", ROMX
INCLUDE "maps/TinTower1F.asm"

SECTION "Map Scripts: TinTower2F", ROMX
INCLUDE "maps/TinTower2F.asm"

SECTION "Map Scripts: TinTower3F", ROMX
INCLUDE "maps/TinTower3F.asm"

SECTION "Map Scripts: TinTower4F", ROMX
INCLUDE "maps/TinTower4F.asm"

SECTION "Map Scripts: TinTower5F", ROMX
INCLUDE "maps/TinTower5F.asm"

SECTION "Map Scripts: TinTower6F", ROMX
INCLUDE "maps/TinTower6F.asm"

SECTION "Map Scripts: TinTower7F", ROMX
INCLUDE "maps/TinTower7F.asm"

SECTION "Map Scripts: TinTower8F", ROMX
INCLUDE "maps/TinTower8F.asm"

SECTION "Map Scripts: TinTower9F", ROMX
INCLUDE "maps/TinTower9F.asm"

SECTION "Map Scripts: BurnedTower1F", ROMX
INCLUDE "maps/BurnedTower1F.asm"

SECTION "Map Scripts: BurnedTowerB1F", ROMX
INCLUDE "maps/BurnedTowerB1F.asm"

SECTION "Map Scripts: CeruleanGymBadgeSpeechHouse", ROMX
INCLUDE "maps/CeruleanGymBadgeSpeechHouse.asm"

SECTION "Map Scripts: CeruleanTradeSpeechHouse", ROMX
INCLUDE "maps/CeruleanTradeSpeechHouse.asm"

SECTION "Map Scripts: CeruleanPokecenter1F", ROMX
INCLUDE "maps/CeruleanPokecenter1F.asm"

SECTION "Map Scripts: CeruleanGym", ROMX
INCLUDE "maps/CeruleanGym.asm"

SECTION "Map Scripts: CeruleanMart", ROMX
INCLUDE "maps/CeruleanMart.asm"

SECTION "Map Scripts: Route10Pokecenter1F", ROMX
INCLUDE "maps/Route10Pokecenter1F.asm"

SECTION "Map Scripts: PowerPlant", ROMX
INCLUDE "maps/PowerPlant.asm"

SECTION "Map Scripts: BillsHouse", ROMX
INCLUDE "maps/BillsHouse.asm"

SECTION "Map Scripts: FightingDojo", ROMX
INCLUDE "maps/FightingDojo.asm"

SECTION "Map Scripts: SaffronGym", ROMX
INCLUDE "maps/SaffronGym.asm"

SECTION "Map Scripts: SaffronMart", ROMX
INCLUDE "maps/SaffronMart.asm"

SECTION "Map Scripts: SaffronPokecenter1F", ROMX
INCLUDE "maps/SaffronPokecenter1F.asm"

SECTION "Map Scripts: MrPsychicsHouse", ROMX
INCLUDE "maps/MrPsychicsHouse.asm"

SECTION "Map Scripts: CopycatsHouse1F", ROMX
INCLUDE "maps/CopycatsHouse1F.asm"

SECTION "Map Scripts: Route5UndergroundPathEntrance", ROMX
INCLUDE "maps/Route5UndergroundPathEntrance.asm"

SECTION "Map Scripts: Route5SaffronGate", ROMX
INCLUDE "maps/Route5SaffronGate.asm"

SECTION "Map Scripts: Route5CleanseTagHouse", ROMX
INCLUDE "maps/Route5CleanseTagHouse.asm"

SECTION "Map Scripts: PewterCity", ROMX
INCLUDE "maps/PewterCity.asm"

SECTION "Map Scripts: WhirlIslandNW", ROMX
INCLUDE "maps/WhirlIslandNW.asm"

SECTION "Map Scripts: WhirlIslandNE", ROMX
INCLUDE "maps/WhirlIslandNE.asm"

SECTION "Map Scripts: WhirlIslandSW", ROMX
INCLUDE "maps/WhirlIslandSW.asm"

SECTION "Map Scripts: WhirlIslandCave", ROMX
INCLUDE "maps/WhirlIslandCave.asm"

SECTION "Map Scripts: WhirlIslandSE", ROMX
INCLUDE "maps/WhirlIslandSE.asm"

SECTION "Map Scripts: WhirlIslandB1F", ROMX
INCLUDE "maps/WhirlIslandB1F.asm"

SECTION "Map Scripts: WhirlIslandB2F", ROMX
INCLUDE "maps/WhirlIslandB2F.asm"

SECTION "Map Scripts: WhirlIslandLugiaChamber", ROMX
INCLUDE "maps/WhirlIslandLugiaChamber.asm"

SECTION "Map Scripts: SilverCaveRoom1", ROMX
INCLUDE "maps/SilverCaveRoom1.asm"

SECTION "Map Scripts: SilverCaveRoom2", ROMX
INCLUDE "maps/SilverCaveRoom2.asm"

SECTION "Map Scripts: SilverCaveItemRooms", ROMX
INCLUDE "maps/SilverCaveItemRooms.asm"

SECTION "Map Scripts: DarkCaveVioletEntrance", ROMX
INCLUDE "maps/DarkCaveVioletEntrance.asm"

SECTION "Map Scripts: DarkCaveBlackthornEntrance", ROMX
INCLUDE "maps/DarkCaveBlackthornEntrance.asm"

SECTION "Map Scripts: DragonsDen1F", ROMX
INCLUDE "maps/DragonsDen1F.asm"

SECTION "Map Scripts: DragonsDenB1F", ROMX
INCLUDE "maps/DragonsDenB1F.asm"

SECTION "Map Scripts: DragonShrine", ROMX
INCLUDE "maps/DragonShrine.asm"

SECTION "Map Scripts: TohjoFalls", ROMX
INCLUDE "maps/TohjoFalls.asm"

SECTION "Map Scripts: AzaleaPokecenter1F", ROMX
INCLUDE "maps/AzaleaPokecenter1F.asm"

SECTION "Map Scripts: CharcoalKiln", ROMX
INCLUDE "maps/CharcoalKiln.asm"

SECTION "Map Scripts: AzaleaMart", ROMX
INCLUDE "maps/AzaleaMart.asm"

SECTION "Map Scripts: AzaleaGym", ROMX
INCLUDE "maps/AzaleaGym.asm"

SECTION "Map Scripts: KurtsHouse", ROMX
INCLUDE "maps/KurtsHouse.asm"

SECTION "Map Scripts: MahoganyTown", ROMX
INCLUDE "maps/MahoganyTown.asm"

SECTION "Map Scripts: Route32", ROMX
INCLUDE "maps/Route32.asm"

SECTION "Map Scripts: VermilionFishingSpeechHouse", ROMX
INCLUDE "maps/VermilionFishingSpeechHouse.asm"

SECTION "Map Scripts: VermilionPokecenter1F", ROMX
INCLUDE "maps/VermilionPokecenter1F.asm"

SECTION "Map Scripts: PokemonFanClub", ROMX
INCLUDE "maps/PokemonFanClub.asm"

SECTION "Map Scripts: VermilionMagnetTrainSpeechHouse", ROMX
INCLUDE "maps/VermilionMagnetTrainSpeechHouse.asm"

SECTION "Map Scripts: VermilionMart", ROMX
INCLUDE "maps/VermilionMart.asm"

SECTION "Map Scripts: VermilionDiglettsCaveSpeechHouse", ROMX
INCLUDE "maps/VermilionDiglettsCaveSpeechHouse.asm"

SECTION "Map Scripts: VermilionGym", ROMX
INCLUDE "maps/VermilionGym.asm"

SECTION "Map Scripts: Route6SaffronGate", ROMX
INCLUDE "maps/Route6SaffronGate.asm"

SECTION "Map Scripts: Route6UndergroundPathEntrance", ROMX
INCLUDE "maps/Route6UndergroundPathEntrance.asm"

SECTION "Map Scripts: Pokecenter2F", ROMX
INCLUDE "maps/Pokecenter2F.asm"

SECTION "Map Scripts: TradeCenter", ROMX
INCLUDE "maps/TradeCenter.asm"
INCLUDE "maps/Colosseum.asm"

SECTION "Map Scripts: TimeCapsule", ROMX
INCLUDE "maps/TimeCapsule.asm"

SECTION "Map Scripts: WildAreaPokecenter", ROMX
INCLUDE "maps/WildAreaPokecenter.asm"

SECTION "Map Scripts: EmbeddedTower", ROMX
INCLUDE "maps/EmbeddedTower.asm"

SECTION "Map Scripts: CliffCaveB1F", ROMX
INCLUDE "maps/CliffCaveB1F.asm"

SECTION "Map Scripts: MoveDeletersHouse", ROMX
INCLUDE "maps/MoveDeletersHouse.asm"

SECTION "Map Scripts: BlackthornGym1F", ROMX
INCLUDE "maps/BlackthornGym1F.asm"

SECTION "Map Scripts: BlackthornGym2F", ROMX
INCLUDE "maps/BlackthornGym2F.asm"

SECTION "Map Scripts: BlackthornDragonSpeechHouse", ROMX
INCLUDE "maps/BlackthornDragonSpeechHouse.asm"

SECTION "Map Scripts: RivalsHouse1F", ROMX
INCLUDE "maps/RivalsHouse1F.asm"

SECTION "Map Scripts: BlackthornMart", ROMX
INCLUDE "maps/BlackthornMart.asm"

SECTION "Map Scripts: BlackthornPokecenter1F", ROMX
INCLUDE "maps/BlackthornPokecenter1F.asm"

SECTION "Map Scripts: SafariZoneWardensHome", ROMX
INCLUDE "maps/SafariZoneWardensHome.asm"

SECTION "Map Scripts: CherrygroveMart", ROMX
INCLUDE "maps/CherrygroveMart.asm"

SECTION "Map Scripts: CherrygrovePokecenter1F", ROMX
INCLUDE "maps/CherrygrovePokecenter1F.asm"

SECTION "Map Scripts: CherrygroveGymSpeechHouse", ROMX
INCLUDE "maps/CherrygroveGymSpeechHouse.asm"

SECTION "Map Scripts: GuideGentsHouse", ROMX
INCLUDE "maps/GuideGentsHouse.asm"

SECTION "Map Scripts: CherrygroveEvolutionSpeechHouse", ROMX
INCLUDE "maps/CherrygroveEvolutionSpeechHouse.asm"

SECTION "Map Scripts: Route30BerryHouse", ROMX
INCLUDE "maps/Route30BerryHouse.asm"

SECTION "Map Scripts: MrPokemonsHouse", ROMX
INCLUDE "maps/MrPokemonsHouse.asm"

SECTION "Map Scripts: AzaleaTown", ROMX
INCLUDE "maps/AzaleaTown.asm"

SECTION "Map Scripts: SaffronCity", ROMX
INCLUDE "maps/SaffronCity.asm"

SECTION "Map Scripts: MahoganyRedGyaradosSpeechHouse", ROMX
INCLUDE "maps/MahoganyRedGyaradosSpeechHouse.asm"

SECTION "Map Scripts: MahoganyGym", ROMX
INCLUDE "maps/MahoganyGym.asm"

SECTION "Map Scripts: MahoganyPokecenter1F", ROMX
INCLUDE "maps/MahoganyPokecenter1F.asm"

SECTION "Map Scripts: Route42EcruteakGate", ROMX
INCLUDE "maps/Route42EcruteakGate.asm"

SECTION "Map Scripts: LakeOfRageHiddenPowerHouse", ROMX
INCLUDE "maps/LakeOfRageHiddenPowerHouse.asm"

SECTION "Map Scripts: LakeOfRageMagikarpHouse", ROMX
INCLUDE "maps/LakeOfRageMagikarpHouse.asm"

SECTION "Map Scripts: Route43MahoganyGate", ROMX
INCLUDE "maps/Route43MahoganyGate.asm"

SECTION "Map Scripts: Route43Gate", ROMX
INCLUDE "maps/Route43Gate.asm"

SECTION "Map Scripts: RedsHouse1F", ROMX
INCLUDE "maps/RedsHouse1F.asm"
INCLUDE "maps/BluesHouse.asm"

SECTION "Map Scripts: RedsHouse2F", ROMX
INCLUDE "maps/RedsHouse2F.asm"

SECTION "Map Scripts: OaksLab", ROMX
INCLUDE "maps/OaksLab.asm"

SECTION "Map Scripts: Route35", ROMX
INCLUDE "maps/Route35.asm"

SECTION "Map Scripts: Route43", ROMX
INCLUDE "maps/Route43.asm"

SECTION "Map Scripts: MastersHouse1F", ROMX
INCLUDE "maps/MastersHouse1F.asm"

SECTION "Map Scripts: HoOhLugiaRoom", ROMX
INCLUDE "maps/HoOhLugiaRoom.asm"

SECTION "Map Scripts: CianwoodCity", ROMX
INCLUDE "maps/CianwoodCity.asm"

SECTION "Map Scripts: Route27", ROMX
INCLUDE "maps/Route27.asm"

SECTION "Map Scripts: Route29", ROMX
INCLUDE "maps/Route29.asm"

SECTION "Map Scripts: Route30", ROMX
INCLUDE "maps/Route30.asm"

SECTION "Map Scripts: Route38", ROMX
INCLUDE "maps/Route38.asm"

SECTION "Map Scripts: Route13", ROMX
INCLUDE "maps/Route13.asm"

SECTION "Map Scripts: PewterNidoranSpeechHouse", ROMX
INCLUDE "maps/PewterNidoranSpeechHouse.asm"

SECTION "Map Scripts: PewterGym", ROMX
INCLUDE "maps/PewterGym.asm"

SECTION "Map Scripts: PewterMart", ROMX
INCLUDE "maps/PewterMart.asm"

SECTION "Map Scripts: PewterPokecenter1F", ROMX
INCLUDE "maps/PewterPokecenter1F.asm"

SECTION "Map Scripts: PewterSnoozeSpeechHouse", ROMX
INCLUDE "maps/PewterSnoozeSpeechHouse.asm"

SECTION "Map Scripts: CherrygroveCity", ROMX
INCLUDE "maps/CherrygroveCity.asm"

SECTION "Map Scripts: EcruteakCity", ROMX
INCLUDE "maps/EcruteakCity.asm"

SECTION "Map Scripts: Route26", ROMX
INCLUDE "maps/Route26.asm"

SECTION "Map Scripts: Route28", ROMX
INCLUDE "maps/Route28.asm"

SECTION "Map Scripts: Route31", ROMX
INCLUDE "maps/Route31.asm"

SECTION "Map Scripts: Route39", ROMX
INCLUDE "maps/Route39.asm"

SECTION "Map Scripts: Route40", ROMX
INCLUDE "maps/Route40.asm"

SECTION "Map Scripts: Route41", ROMX
INCLUDE "maps/Route41.asm"

SECTION "Map Scripts: RocketLairHallway3", ROMX
INCLUDE "maps/RocketLairHallway3.asm"

SECTION "Map Scripts: RocketLairBossRoom", ROMX
INCLUDE "maps/RocketLairBossRoom.asm"

SECTION "Map Scripts: NewBarkTown", ROMX
INCLUDE "maps/NewBarkTown.asm"

SECTION "Map Scripts: VioletCity", ROMX
INCLUDE "maps/VioletCity.asm"

SECTION "Map Scripts: OlivineCity", ROMX
INCLUDE "maps/OlivineCity.asm"

SECTION "Map Scripts: Route37", ROMX
INCLUDE "maps/Route37.asm"

SECTION "Map Scripts: Route42", ROMX
INCLUDE "maps/Route42.asm"

SECTION "Map Scripts: Route46", ROMX
INCLUDE "maps/Route46.asm"

SECTION "Map Scripts: ViridianCity", ROMX
INCLUDE "maps/ViridianCity.asm"

SECTION "Map Scripts: CeladonCity", ROMX
INCLUDE "maps/CeladonCity.asm"

SECTION "Map Scripts: VermilionCity", ROMX
INCLUDE "maps/VermilionCity.asm"

SECTION "Map Scripts: MastersHouse2F", ROMX
INCLUDE "maps/MastersHouse2F.asm"

SECTION "Map Scripts: BlackthornCity", ROMX
INCLUDE "maps/BlackthornCity.asm"

SECTION "Map Scripts: TeamRocketBaseJail", ROMX
INCLUDE "maps/TeamRocketBaseJail.asm"

SECTION "Map Scripts: Route33", ROMX
INCLUDE "maps/Route33.asm"

SECTION "Map Scripts: Route2", ROMX
INCLUDE "maps/Route2.asm"

SECTION "Map Scripts: Route1", ROMX
INCLUDE "maps/Route1.asm"

SECTION "Map Scripts: PalletTown", ROMX
INCLUDE "maps/PalletTown.asm"

SECTION "Map Scripts: Route21", ROMX
INCLUDE "maps/Route21.asm"

SECTION "Map Scripts: CinnabarIsland", ROMX
INCLUDE "maps/CinnabarIsland.asm"

SECTION "Map Scripts: Route20", ROMX
INCLUDE "maps/Route20.asm"

SECTION "Map Scripts: Route18", ROMX
INCLUDE "maps/Route18.asm"

SECTION "Map Scripts: Route17", ROMX
INCLUDE "maps/Route17.asm"

SECTION "Map Scripts: Route16", ROMX
INCLUDE "maps/Route16.asm"

SECTION "Map Scripts: Route7", ROMX
INCLUDE "maps/Route7.asm"

SECTION "Map Scripts: Route14", ROMX
INCLUDE "maps/Route14.asm"

SECTION "Map Scripts: LavenderTown", ROMX
INCLUDE "maps/LavenderTown.asm"

SECTION "Map Scripts: Route6", ROMX
INCLUDE "maps/Route6.asm"

SECTION "Map Scripts: Route5", ROMX
INCLUDE "maps/Route5.asm"

SECTION "Map Scripts: Route24", ROMX
INCLUDE "maps/Route24.asm"

SECTION "Map Scripts: Route3", ROMX
INCLUDE "maps/Route3.asm"

SECTION "Map Scripts: Route4", ROMX
INCLUDE "maps/Route4.asm"

SECTION "Map Scripts: Route10South", ROMX
INCLUDE "maps/Route10South.asm"

SECTION "Map Scripts: Route23", ROMX
INCLUDE "maps/Route23.asm"

SECTION "Map Scripts: SilverCavePokecenter1F", ROMX
INCLUDE "maps/SilverCavePokecenter1F.asm"

SECTION "Map Scripts: Route28SteelWingHouse", ROMX
INCLUDE "maps/Route28SteelWingHouse.asm"

SECTION "Map Scripts: Route12SuperRodHouse", ROMX
INCLUDE "maps/Route12SuperRodHouse.asm"

SECTION "Map Scripts: WildAreaOutside", ROMX
INCLUDE "maps/WildAreaOutside.asm"

SECTION "Map Scripts: RocketLairHallway1", ROMX
INCLUDE "maps/RocketLairHallway1.asm"

SECTION "Map Scripts: RocketLairHallway2", ROMX
INCLUDE "maps/RocketLairHallway2.asm"

SECTION "Map Scripts: BattleTower1F", ROMX
INCLUDE "maps/BattleTower1F.asm"
INCLUDE "maps/BattleTowerHallway.asm"
INCLUDE "maps/BattleTowerElevator.asm"
INCLUDE "maps/BattleTowerBattleRoom.asm"

SECTION "Map Scripts: LighthouseElevator", ROMX
INCLUDE "maps/LighthouseElevator.asm"

SECTION "Map Scripts: RivalsHouse2F", ROMX
INCLUDE "maps/RivalsHouse2F.asm"

SECTION "Map Scripts: GoldenrodJail", ROMX
INCLUDE "maps/GoldenrodJail.asm"

SECTION "Map Scripts: EcruteakMoveTutorHouse", ROMX
INCLUDE "maps/EcruteakMoveTutorHouse.asm"

SECTION "Map Scripts: Route40BattleTowerGate", ROMX
INCLUDE "maps/Route40BattleTowerGate.asm"

SECTION "Map Scripts: DarkCaveNewEntrance", ROMX
INCLUDE "maps/DarkCaveNewEntrance.asm"

SECTION "Map Scripts: Route2NuggetHouse", ROMX
INCLUDE "maps/Route2NuggetHouse.asm"

SECTION "Map Scripts: ViridianPokecenter1F", ROMX
INCLUDE "maps/ViridianPokecenter1F.asm"

SECTION "Map Scripts: OlivineLighthouse6F", ROMX
INCLUDE "maps/OlivineLighthouse6F.asm"

SECTION "Map Scripts: Route48", ROMX
INCLUDE "maps/Route48.asm"

SECTION "Map Scripts: WildArea4", ROMX
INCLUDE "maps/WildArea4.asm"

SECTION "Map Scripts: WildAreaMart", ROMX
INCLUDE "maps/WildAreaMart.asm"

SECTION "Map Scripts: WildArea1", ROMX
INCLUDE "maps/WildArea1.asm"

SECTION "Map Scripts: WildArea23", ROMX
INCLUDE "maps/WildArea23.asm"

SECTION "Map Scripts: WildAreaCave", ROMX
INCLUDE "maps/WildAreaCave.asm"

SECTION "Map Scripts: WildArea5", ROMX
INCLUDE "maps/WildArea5.asm"

SECTION "Map Scripts: GoldenrodFlowerShop", ROMX
INCLUDE "maps/GoldenrodFlowerShop.asm"

SECTION "Map Scripts: GoldenrodBikeShop", ROMX
INCLUDE "maps/GoldenrodBikeShop.asm"

SECTION "Map Scripts: GoldenrodCity", ROMX
INCLUDE "maps/GoldenrodCity.asm"

SECTION "Map Scripts: FossilHouse", ROMX
INCLUDE "maps/FossilHouse.asm"

SECTION "Map Scripts: PokemonMansion1F", ROMX
INCLUDE "maps/PokemonMansion1F.asm"

SECTION "Map Scripts: SilverCaveOutside", ROMX
INCLUDE "maps/SilverCaveOutside.asm"

SECTION "Map Scripts: BattleTowerOutside", ROMX
INCLUDE "maps/BattleTowerOutside.asm"

SECTION "Map Scripts: BellchimePath", ROMX
INCLUDE "maps/BellchimePath.asm"

SECTION "Map Scripts: CliffsEdgeGate", ROMX
INCLUDE "maps/CliffsEdgeGate.asm"

SECTION "Map Scripts: CliffCave", ROMX
INCLUDE "maps/CliffCave.asm"

SECTION "Map Scripts: ViridianMart", ROMX
INCLUDE "maps/ViridianMart.asm"

SECTION "Map Scripts: PokeSeersHouse", ROMX
INCLUDE "maps/PokeSeersHouse.asm"

SECTION "Map Scripts: BurnedTower2F", ROMX
INCLUDE "maps/BurnedTower2F.asm"

SECTION "Map Scripts: Route2Gate", ROMX
INCLUDE "maps/Route2Gate.asm"

SECTION "Map Scripts: Route47", ROMX
INCLUDE "maps/Route47.asm"

SECTION "Map Scripts: Route19", ROMX
INCLUDE "maps/Route19.asm"

SECTION "Map Scripts: Route25", ROMX
INCLUDE "maps/Route25.asm"

SECTION "Map Scripts: RocketLairBreakRoom", ROMX
INCLUDE "maps/RocketLairBreakRoom.asm"

SECTION "Map Scripts: Route10North", ROMX
INCLUDE "maps/Route10North.asm"

SECTION "Map Scripts: Route12", ROMX
INCLUDE "maps/Route12.asm"

SECTION "Map Scripts: CinnabarPokecenter1F", ROMX
INCLUDE "maps/CinnabarPokecenter1F.asm"

SECTION "Map Scripts: Route19FuchsiaGate", ROMX
INCLUDE "maps/Route19FuchsiaGate.asm"

SECTION "Map Scripts: SlowpokeWellB1F", ROMX
INCLUDE "maps/SlowpokeWellB1F.asm"

SECTION "Map Scripts: SlowpokeWellB2F", ROMX
INCLUDE "maps/SlowpokeWellB2F.asm"

SECTION "Map Scripts: ViridianForest", ROMX
INCLUDE "maps/ViridianForest.asm"

SECTION "Map Scripts: BillsBrothersHouse", ROMX
INCLUDE "maps/BillsBrothersHouse.asm"

SECTION "Map Scripts: Route15FuchsiaGate", ROMX
INCLUDE "maps/Route15FuchsiaGate.asm"

SECTION "Map Scripts: Route9", ROMX
INCLUDE "maps/Route9.asm"

SECTION "Map Scripts: CherrygroveFisherHouse", ROMX
INCLUDE "maps/CherrygroveFisherHouse.asm"

SECTION "Map Scripts: LakeOfRagePokecenter1F", ROMX
INCLUDE "maps/LakeOfRagePokecenter1F.asm"

SECTION "Map Scripts: LakeOfRageMart", ROMX
INCLUDE "maps/LakeOfRageMart.asm"

SECTION "Map Scripts: CeruleanBikeShop", ROMX
INCLUDE "maps/CeruleanBikeShop.asm"

SECTION "Map Scripts: NownRoom", ROMX
INCLUDE "maps/NownRoom.asm"

SECTION "Map Scripts: NownPuzzleRoom", ROMX
INCLUDE "maps/NownPuzzleRoom.asm"

SECTION "Map Scripts: PokemonMansion2F", ROMX
INCLUDE "maps/PokemonMansion2F.asm"

SECTION "Map Scripts: PokemonMansion3F", ROMX
INCLUDE "maps/PokemonMansion3F.asm"

SECTION "Map Scripts: PokemonMansionB1F", ROMX
INCLUDE "maps/PokemonMansionB1F.asm"

SECTION "Map Scripts: CinnabarVolcano1F", ROMX
INCLUDE "maps/CinnabarVolcano1F.asm"

SECTION "Map Scripts: CinnabarVolcanoB1F", ROMX
INCLUDE "maps/CinnabarVolcanoB1F.asm"

SECTION "Map Scripts: CinnabarVolcanoB2F", ROMX
INCLUDE "maps/CinnabarVolcanoB2F.asm"

SECTION "Map Scripts: CinnabarIslandMart", ROMX
INCLUDE "maps/CinnabarIslandMart.asm"

SECTION "Map Scripts: CinnabarIslandGym", ROMX
INCLUDE "maps/CinnabarIslandGym.asm"

SECTION "Map Scripts: GlitchCity", ROMX
INCLUDE "maps/GlitchCity.asm"

SECTION "Map Scripts: SeafoamIsland1F", ROMX
INCLUDE "maps/SeafoamIsland1F.asm"

SECTION "Map Scripts: SeafoamIslandB1F", ROMX
INCLUDE "maps/SeafoamIslandB1F.asm"

SECTION "Map Scripts: SeafoamIslandB2F", ROMX
INCLUDE "maps/SeafoamIslandB2F.asm"

SECTION "Map Scripts: SeafoamIslandB3F", ROMX
INCLUDE "maps/SeafoamIslandB3F.asm"

SECTION "Map Scripts: SeafoamIslandB4F", ROMX
INCLUDE "maps/SeafoamIslandB4F.asm"

SECTION "Map Scripts: CeruleanCave1F", ROMX
INCLUDE "maps/CeruleanCave1F.asm"

SECTION "Map Scripts: CeruleanCaveB1F", ROMX
INCLUDE "maps/CeruleanCaveB1F.asm"

SECTION "Map Scripts: CeruleanCave2F", ROMX
INCLUDE "maps/CeruleanCave2F.asm"

SECTION "Map Scripts: FuchsiaMart", ROMX
INCLUDE "maps/FuchsiaMart.asm"

SECTION "Map Scripts: FuchsiaGym", ROMX
INCLUDE "maps/FuchsiaGym.asm"

SECTION "Map Scripts: FuchsiaPokecenter1F", ROMX
INCLUDE "maps/FuchsiaPokecenter1F.asm"

SECTION "Map Scripts: GhostHouse", ROMX
INCLUDE "maps/GhostHouse.asm"

SECTION "Map Scripts: FedHideout1F", ROMX
INCLUDE "maps/FedHideout1F.asm"

SECTION "Map Scripts: FedHideoutB1F", ROMX
INCLUDE "maps/FedHideoutB1F.asm"

SECTION "Map Scripts: FedHideoutB2F", ROMX
INCLUDE "maps/FedHideoutB2F.asm"

SECTION "Map Scripts: FedHideoutB3F", ROMX
INCLUDE "maps/FedHideoutB3F.asm"

SECTION "Map Scripts: FedHideoutB4F", ROMX
INCLUDE "maps/FedHideoutB4F.asm"

SECTION "Map Scripts: FedHideoutElevator", ROMX
INCLUDE "maps/FedHideoutElevator.asm"

SECTION "Map Scripts: SilverCaveRestRoom", ROMX
INCLUDE "maps/SilverCaveRestRoom.asm"

SECTION "Map Scripts: SilverCaveSummitOutside", ROMX
INCLUDE "maps/SilverCaveSummitOutside.asm"

SECTION "Map Scripts: MtSilverSummit", ROMX
INCLUDE "maps/MtSilverSummit.asm"

SECTION "Map Scripts: GoldCrystalHouse", ROMX
INCLUDE "maps/GoldCrystalHouse.asm"

SECTION "Map Scripts: SilverCaveMewRoom", ROMX
INCLUDE "maps/SilverCaveMewRoom.asm"

SECTION "Map Scripts: Route44", ROMX
INCLUDE "maps/Route44.asm"

SECTION "Map Scripts: Route45", ROMX
INCLUDE "maps/Route45.asm"

SECTION "Map Scripts: Route31VioletGate", ROMX
INCLUDE "maps/Route31VioletGate.asm"

SECTION "Map Scripts: Route36", ROMX
INCLUDE "maps/Route36.asm"

SECTION "Map Scripts: FuchsiaCity", ROMX
INCLUDE "maps/FuchsiaCity.asm"

SECTION "Map Scripts: ViridianGym", ROMX
INCLUDE "maps/ViridianGym.asm"

SECTION "Map Scripts: Route27SandstormHouse", ROMX
INCLUDE "maps/Route27SandstormHouse.asm"

SECTION "Map Scripts: SootheBellHouse", ROMX
INCLUDE "maps/SootheBellHouse.asm"

SECTION "Map Scripts: Route15", ROMX
INCLUDE "maps/Route15.asm"

SECTION "Map Scripts: DracoScene", ROMX
INCLUDE "maps/DracoScene.asm"

SECTION "Map Scripts: DahliaScene", ROMX
INCLUDE "maps/DahliaScene.asm"

SECTION "Map Scripts: HoOhTowerScene", ROMX
INCLUDE "maps/HoOhTowerScene.asm"

SECTION "Map Scripts: SilphCo1F", ROMX
INCLUDE "maps/SilphCo1F.asm"

SECTION "Map Scripts: Route36VioletGate", ROMX
INCLUDE "maps/Route36VioletGate.asm"

SECTION "Map Scripts: BerryCafe", ROMX
INCLUDE "maps/BerryCafe.asm"

SECTION "Map Scripts: InfantGrove", ROMX
INCLUDE "maps/InfantGrove.asm"

SECTION "Map Scripts: OneIsland", ROMX
INCLUDE "maps/OneIsland.asm"

SECTION "Map Scripts: TreasureBeach", ROMX
INCLUDE "maps/TreasureBeach.asm"

SECTION "Map Scripts: KindleRoad", ROMX
INCLUDE "maps/KindleRoad.asm"

SECTION "Map Scripts: MtEmberOutside", ROMX
INCLUDE "maps/MtEmberOutside.asm"

SECTION "Map Scripts: OneIslandPokecenter", ROMX
INCLUDE "maps/OneIslandPokecenter.asm"

SECTION "Map Scripts: TwoIsland", ROMX
INCLUDE "maps/TwoIsland.asm"

SECTION "Map Scripts: CapeBrink", ROMX
INCLUDE "maps/CapeBrink.asm"

SECTION "Map Scripts: ThreeIsland", ROMX
INCLUDE "maps/ThreeIsland.asm"

SECTION "Map Scripts: BondBridge", ROMX
INCLUDE "maps/BondBridge.asm"

SECTION "Map Scripts: BerryForest", ROMX
INCLUDE "maps/BerryForest.asm"

SECTION "Map Scripts: FourIsland", ROMX
INCLUDE "maps/FourIsland.asm"

SECTION "Map Scripts: IcefallCaveEntrance", ROMX
INCLUDE "maps/IcefallCaveEntrance.asm"

SECTION "Map Scripts: IcefallCave1F", ROMX
INCLUDE "maps/IcefallCave1F.asm"

SECTION "Map Scripts: IcefallCave2F", ROMX
INCLUDE "maps/IcefallCave2F.asm"

SECTION "Map Scripts: IcefallCaveBackCave", ROMX
INCLUDE "maps/IcefallCaveBackCave.asm"

SECTION "Map Scripts: TwoIslandPokecenter", ROMX
INCLUDE "maps/TwoIslandPokecenter.asm"

SECTION "Map Scripts: ThreeIslandPokecenter", ROMX
INCLUDE "maps/ThreeIslandPokecenter.asm"

SECTION "Map Scripts: FourIslandPokecenter", ROMX
INCLUDE "maps/FourIslandPokecenter.asm"

SECTION "Map Scripts: FiveIsland", ROMX
INCLUDE "maps/FiveIsland.asm"

SECTION "Map Scripts: FiveIsleMeadow", ROMX
INCLUDE "maps/FiveIsleMeadow.asm"

SECTION "Map Scripts: VermilionPort", ROMX
INCLUDE "maps/VermilionPort.asm"
INCLUDE "maps/OneIslandPort.asm"
INCLUDE "maps/TwoIslandPort.asm"
INCLUDE "maps/ThreeIslandPort.asm"
INCLUDE "maps/FourIslandPort.asm"
INCLUDE "maps/FiveIslandPort.asm"
INCLUDE "maps/SevenIslandPort.asm"
INCLUDE "maps/SixIslandPort.asm"

SECTION "Map Scripts: DottedHoleEntrance", ROMX
INCLUDE "maps/DottedHoleEntrance.asm"

SECTION "Map Scripts: DottedHoleB1F", ROMX
INCLUDE "maps/DottedHoleB1F.asm"

SECTION "Map Scripts: DottedHoleB2F", ROMX
INCLUDE "maps/DottedHoleB2F.asm"

SECTION "Map Scripts: DottedHoleB3F", ROMX
INCLUDE "maps/DottedHoleB3F.asm"

SECTION "Map Scripts: DottedHoleB4F", ROMX
INCLUDE "maps/DottedHoleB4F.asm"

SECTION "Map Scripts: RegisteelChamber", ROMX
INCLUDE "maps/RegisteelChamber.asm"

SECTION "Map Scripts: RegirockPuzzleChamber", ROMX
INCLUDE "maps/RegirockPuzzleChamber.asm"

SECTION "Map Scripts: RegirockChamber", ROMX
INCLUDE "maps/RegirockChamber.asm"

SECTION "Map Scripts: AlteringCave", ROMX
INCLUDE "maps/AlteringCave.asm"

SECTION "Map Scripts: SevenIsland", ROMX
INCLUDE "maps/SevenIsland.asm"

SECTION "Map Scripts: SevaultCanyon", ROMX
INCLUDE "maps/SevaultCanyon.asm"

SECTION "Map Scripts: TanobiRuins", ROMX
INCLUDE "maps/TanobiRuins.asm"

SECTION "Map Scripts: OnaganTempleOutside", ROMX
INCLUDE "maps/OnaganTempleOutside.asm"

SECTION "Map Scripts: FiveIslandPokecenter", ROMX
INCLUDE "maps/FiveIslandPokecenter.asm"

SECTION "Map Scripts: MemorialIsland", ROMX
INCLUDE "maps/MemorialIsland.asm"

SECTION "Map Scripts: WaterLabyrinth", ROMX
INCLUDE "maps/WaterLabyrinth.asm"

SECTION "Map Scripts: ResortGorgeous", ROMX
INCLUDE "maps/ResortGorgeous.asm"

SECTION "Map Scripts: CeliosHouse", ROMX
INCLUDE "maps/CeliosHouse.asm"

SECTION "Map Scripts: OneIslandHouse", ROMX
INCLUDE "maps/OneIslandHouse.asm"

SECTION "Map Scripts: SevenIslandMastersHouse", ROMX
INCLUDE "maps/SevenIslandMastersHouse.asm"

SECTION "Map Scripts: SevenIslandPokecenter", ROMX
INCLUDE "maps/SevenIslandPokecenter.asm"

SECTION "Map Scripts: SevenIslandMart", ROMX
INCLUDE "maps/SevenIslandMart.asm"

SECTION "Map Scripts: CapeBrinkHouse", ROMX
INCLUDE "maps/CapeBrinkHouse.asm"

SECTION "Map Scripts: TwoIslandHouse", ROMX
INCLUDE "maps/TwoIslandHouse.asm"

SECTION "Map Scripts: TwoIslandGameHouse", ROMX
INCLUDE "maps/TwoIslandGameHouse.asm"

SECTION "Map Scripts: RegicePuzzleChamber", ROMX
INCLUDE "maps/RegicePuzzleChamber.asm"

SECTION "Map Scripts: RegiceChamber", ROMX
INCLUDE "maps/RegiceChamber.asm"

SECTION "Map Scripts: ThreeIslandMart", ROMX
INCLUDE "maps/ThreeIslandMart.asm"

SECTION "Map Scripts: RocketWarehouse", ROMX
INCLUDE "maps/RocketWarehouse.asm"

SECTION "Map Scripts: ThreeIslandHouse1", ROMX
INCLUDE "maps/ThreeIslandHouse1.asm"

SECTION "Map Scripts: ThreeIslandHouse2", ROMX
INCLUDE "maps/ThreeIslandHouse2.asm"

SECTION "Map Scripts: ThreeIslandHouse3", ROMX
INCLUDE "maps/ThreeIslandHouse3.asm"

SECTION "Map Scripts: ThreeIslandHouse4", ROMX
INCLUDE "maps/ThreeIslandHouse4.asm"

SECTION "Map Scripts: ThreeIslandHouse5", ROMX
INCLUDE "maps/ThreeIslandHouse5.asm"

SECTION "Map Scripts: FourIslandMart", ROMX
INCLUDE "maps/FourIslandMart.asm"

SECTION "Map Scripts: FourIslandHouse1", ROMX
INCLUDE "maps/FourIslandHouse1.asm"

SECTION "Map Scripts: FourIslandHouse2", ROMX
INCLUDE "maps/FourIslandHouse2.asm"

SECTION "Map Scripts: FourIslandHouse3", ROMX
INCLUDE "maps/FourIslandHouse3.asm"

SECTION "Map Scripts: FourIslandLoreleisHouse", ROMX
INCLUDE "maps/FourIslandLoreleisHouse.asm"

SECTION "Map Scripts: FiveIslandHouse1", ROMX
INCLUDE "maps/FiveIslandHouse1.asm"

SECTION "Map Scripts: FiveIslandHouse2", ROMX
INCLUDE "maps/FiveIslandHouse2.asm"

SECTION "Map Scripts: RegisteelPuzzleChamber", ROMX
INCLUDE "maps/RegisteelPuzzleChamber.asm"

SECTION "Map Scripts: RegielekiPuzzleChamber", ROMX
INCLUDE "maps/RegielekiPuzzleChamber.asm"

SECTION "Map Scripts: OnaganTempleInside", ROMX
INCLUDE "maps/OnaganTempleInside.asm"
INCLUDE "maps/RegigigasChamber.asm"

SECTION "Map Scripts: SixIslandMart", ROMX
INCLUDE "maps/SixIslandMart.asm"

SECTION "Map Scripts: SixIslandHouse", ROMX
INCLUDE "maps/SixIslandHouse.asm"

SECTION "Map Scripts: GreenPathHouse1", ROMX
INCLUDE "maps/GreenPathHouse1.asm"

SECTION "Map Scripts: GreenPathHouse2", ROMX
INCLUDE "maps/GreenPathHouse2.asm"

SECTION "Map Scripts: SevaultCanyonHouse", ROMX
INCLUDE "maps/SevaultCanyonHouse.asm"

SECTION "Map Scripts: TanobiRuinsInside", ROMX
INCLUDE "maps/TanobiRuinsInside.asm"

SECTION "Map Scripts: ScufibChamber", ROMX
INCLUDE "maps/ScufibChamber.asm"

SECTION "Map Scripts: RixyChamber", ROMX
INCLUDE "maps/RixyChamber.asm"

SECTION "Map Scripts: ViapoisChamber", ROMX
INCLUDE "maps/ViapoisChamber.asm"

SECTION "Map Scripts: WildAreaPond", ROMX
INCLUDE "maps/WildAreaPond.asm"

SECTION "Map Scripts: WildAreaIceCave", ROMX
INCLUDE "maps/WildAreaIceCave.asm"

SECTION "Map Scripts: WildArea6", ROMX
INCLUDE "maps/WildArea6.asm"

SECTION "Map Scripts: WildArea7", ROMX
INCLUDE "maps/WildArea7.asm"

SECTION "Map Scripts: MtEmberSummit", ROMX
INCLUDE "maps/MtEmberSummit.asm"

SECTION "Map Scripts: MtEmberInside1", ROMX
INCLUDE "maps/MtEmberInside1.asm"

SECTION "Map Scripts: MtEmberInside2", ROMX
INCLUDE "maps/MtEmberInside2.asm"

SECTION "Map Scripts: MtEmberInside3", ROMX
INCLUDE "maps/MtEmberInside3.asm"

SECTION "Map Scripts: MtEmberInside4", ROMX
INCLUDE "maps/MtEmberInside4.asm"

SECTION "Map Scripts: MtEmberInside7", ROMX
INCLUDE "maps/MtEmberInside7.asm"
INCLUDE "maps/MtEmberInside8.asm"

SECTION "Map Scripts: MtEmberInside72", ROMX
INCLUDE "maps/MtEmberInside72.asm"

SECTION "Map Scripts: MtEmberInside9", ROMX
INCLUDE "maps/MtEmberInside9.asm"

SECTION "Map Scripts: OlivineGym2F", ROMX
INCLUDE "maps/OlivineGym2F.asm"
INCLUDE "maps/OlivineGym1F.asm"
INCLUDE "maps/OlivineGym3F.asm"
INCLUDE "maps/OlivineGym4F.asm"
