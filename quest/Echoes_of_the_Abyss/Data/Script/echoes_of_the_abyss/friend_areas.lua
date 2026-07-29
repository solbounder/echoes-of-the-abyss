require 'origin.common'

local Team = require 'echoes_of_the_abyss.team'
local FriendAreas = {}

-- BEGIN GENERATED FRIEND AREA REGISTRY
FriendAreas.AREAS = {
  ['beau_plains'] = { Id = 3, Allowed = {

    bulbasaur = true, ivysaur = true, venusaur = true,
    chikorita = true, bayleef = true, meganium = true,
    hoppip = true, skiploom = true, jumpluff = true,
    taillow = true, swellow = true, 
    budew = true, roselia = true, roserade = true, 
    cherubi = true, cherrim = true,
    shaymin = true,
    cottonee = true, whimsicott = true,
    petilil = true, lilligant = {min_form = 0, max_form = 0},
    meloetta = true,
    flabebe = true, floette = true, florges = true,
    spritzee = true, aromatisse = true,
    comfey = true,
    gossifleur = true, eldegoss = true,
    sprigatito = true, floragato = true, meowscarada = true,
  
  } },
  ['sky_blue_plains'] = { Id = 4, Allowed = {

    igglybuff = true, jigglypuff = true, wigglytuff = true,
    lickitung = true, lickilicky = true,
    happiny = true, chansey = true, blissey = true,
    girafarig = true, farigiraf = true,
    snubbull = true, granbull = true,
    smeargle = true,
    ralts = true, kirlia = true, gardevoir = true, gallade = true,
    victini = true,
    lillipup = true, herdier = true, stoutland = true,
    audino = true,
    minccino = true, cinccino = true,
    gothita = true, gothorita = true, gothitelle = true,
    furfrou = true,
    swirlix = true, slurpuff = true,
    komala = true,
    wooloo = true, dubwool = true,
    milcery = true, alcremie = true,
    indeedee = true,
    tandemaus = true, maushold = true,
    fidough = true, dachsbun = true
  
  } },
  ['sacred_field'] = { Id = 5, Allowed = {

    entei = true, 
    raikou = true, 	
    suicune = true
  
  } },
  ['echo_cave'] = { Id = 6, Allowed = {

    zubat = true, golbat = true, crobat = true,
    wynaut = true, wobbuffet = true,
    dunsparce = true, dudunsparce = true,
    whismur = true, loudred = true, exploud = true,
    nosepass = true, probopass = true,
    mawile = true,
    woobat = true, swoobat = true,
    ferroseed = true, ferrothorn = true,
    noibat = true, noivern = true,
    nacli = true, naclstack = true, garganacl = true,
  
  } },
  ['dragon_cave'] = { Id = 7, Allowed = {

    bagon = true, shelgon = true, salamence = true,
    axew = true, fraxure = true, haxorus = true,
    druddigon = true,
    deino = true, zweilous = true, hydreigon = true,
    drampa = true,
    dracozolt = true,
    dreepy = true, drakloak = true, dragapult = true
  
  } },
  ['boulder_cave'] = { Id = 8, Allowed = {

    diglett = true, dugtrio = true,
    onix = true, steelix = true,
    roggenrola = true, boldore = true, gigalith = true,
    drilbur = true, excadrill = true,
    durant = true,
    bunnelby = true, diggersby = true,
    carbink = true,
    diancie = true,
    orthworm = true,
    glimmet = true, glimmora = true
  
  } },
  ['cryptic_cave'] = { Id = 9, Allowed = {
mewtwo = true
  } },
  ['decrepit_lab'] = { Id = 10, Allowed = {

    abra = true, kadabra = true, alakazam = true,
    mime_jr = true, mr_mime = true, mr_rime = true,
    porygon = true, porygon2 = true, porygon_z = true,
    ditto = true,
    munna = true, musharna = true,
    solosis = true, duosion = true, reuniclus = true,
    elgyem = true, beheeyem = true,
    genesect = true,
    type_null = true, silvally = true,
    guzzlord = true

  } },
  ['power_plant'] = { Id = 11, Allowed = {

    magnemite = true, magneton = true, magnezone = true,
    voltorb = {min_form = 0, max_form = 0}, electrode = {min_form = 0, max_form = 0}, 
    elekid = true, electabuzz = true, electivire = true,
    rotom = true,
    magearna = true,
  
  } },
  ['mystic_lake'] = { Id = 12, Allowed = {

    lapras = true,
    dratini = true, dragonair = true, dragonite = true,
    uxie = true, mesprit = true, azelf = true
  
  } },
  ['frigid_cavern'] = { Id = 13, Allowed = {

    sandshrew = {min_form = 1, max_form = 1}, sandslash = {min_form = 1, max_form = 1},
    vulpix = {min_form = 1, max_form = 1}, ninetales = {min_form = 1, max_form = 1},
    smoochum = true, jynx = true, 
    sneasel = {min_form = 1, max_form = 1}, sneasler = true,
    swinub = true, piloswine = true, mamoswine = true, 
    delibird = true,
    snorunt = true, glalie = true, froslass = true,
    snover = true, abomasnow = true,
    lilligant = {min_form = 1, max_form = 1},
    darumaka = {min_form = 1, max_form = 1}, darmanitan = {min_form = 1, max_form = 1},
    zorua = {min_form = 1, max_form = 1}, zoroark = {min_form = 1, max_form = 1},
    vanillite = true, vanillish = true, vanilluxe = true,
    braviary = {min_form = 1, max_form = 1},
    amaura = true, aurorus = true,
    crabrawler = true, crabominable = true,
    snom = true, frosmoth = true,
    lastrier = true,
    frigibax = true, arctibax = true, baxcalibur = true,
    chien_pao = true
  
  } },
  ['gourd_swamp'] = { Id = 14, Allowed = {

    wooper = true, quagsire = true, clodsire = true,
    mudkip = true, marshtomp = true, swampert = true, 
    barboach = true, whiscash = true,
    stunfisk = true,
    goomy = true, sliggoo = true, goodra = true,
    mudbray = true, mudsdale = true
  
  } },
  ['poison_swamp'] = { Id = 15, Allowed = {

    grimer = true, muk = true, 
    koffing = true, weezing = true, 
    gulpin = true, swalot = true,
    croagunk = true, toxicroak = true,
    trubbish = true, garbodor = true,
    poipole = true, naganadel = true,
    toxel = true, toxtricity = true,
    shroodle = true, grafaiai = true,
    varoom = true, revavroom = true
  
  } },
  ['mt_deepgreen'] = { Id = 16, Allowed = {

    geodude = true, graveler = true, golem = true,
    cubone = true, marowak = {min_form = 0, max_form = 0},
    gligar = true, gliscor = true,
    shuckle = true,
    teddiursa = true, ursaring = true, ursaluna = true,
    spoink = true, grumpig = true,
    spinda = true,
    buneary = true, lopunny = true,
    cobalion = true,
    skiddo = true, gogoat = true,
    stufful = true, bewear = true,
    lechonk = true, oinkologne = true
  
  } },
  ['mt_cleft'] = { Id = 17, Allowed = {

    charmander = true, charmeleon = true, charizard = true,
    larvitar = true, pupitar = true, tyranitar = true,
    aron = true, lairon = true, aggron = true,
    cranidos = true, rampardos = true, 
    shieldon = true, bastiodon = true,
    gible = true, gabite = true, garchomp = true,
    archen = true, archeops = true,
    terrakion = true,
    tyrunt = true, tyrantrum = true,
    jangmo_o = true, hakamo_o = true, kommo_o = true,
    duraludon = true,
    klawf = true
  
  } },
  ['mt_moonview'] = { Id = 18, Allowed = {

    cleffa = true, clefairy = true, clefable = true,
    ponyta = {min_form = 1, max_form = 1}, rapidash = {min_form = 1, max_form = 1},
    lunatone = true,
    solrock = true,
    jirachi = true,
    cresselia = true,
    espurr = true, meowstic = true,
    hatenna = true, hattrem = true, hatterene = true
  
  } },
  ['mt_discipline'] = { Id = 19, Allowed = {

    machop = true, machoke = true, machamp = true,
    tyrogue = true, hitmonlee = true, hitmonchan = true, hitmontop = true,
    makuhita = true, hariyama = true, 
    meditite = true, medicham = true,
    riolu = true, lucario = true,
    throh = true,
    sawk = true,
    timburr = true, gurdurr = true, conkeldurr = true,
    mienfoo = true, mienshao = true,
    pancham = true, pangoro = true,
    hawlucha = true,
    decidueye = {min_form = 1, max_form = 1},
    falinks = true,
    kubfu = true, urshifu = true
  
  } },
  ['darkness_ridge'] = { Id = 20, Allowed = {

    vulpix = {min_form = 0, max_form = 0}, ninetales = {min_form = 0, max_form = 0},
    gastly = true, haunter = true, gengar = true,
    typhlosion = {min_form = 1, max_form = 1},
    misdreavus = true, mismagius = true,
    sneasel = {min_form = 0, max_form = 0}, weavile = true,
    sableye = true,
    shuppet = true, banette = true,
    duskull = true, dusclops = true, dusknoir = true,
    absol = true,
    spiritomb = true,
    darkrai = true,
    purrloin = true, liepard = true,
    zorua = {min_form = 0, max_form = 0}, zoroark = {min_form = 0, max_form = 0},
    litwick = true, lampent = true, chandelure = true,
    phantump = true, trevenant = true,
    pumpkaboo = true, gourgeist = true,
    oricorio = {min_form = 3, max_form = 3},
    mimikyu = true,
    marshadow = true,
    nickit = true, thievul = true,
    sinistea = true, polteageist = true,
    impidimp = true, morgrem = true, grimmsnarl = true,
    spectrier = true,
    maschiff = true, mabosstiff = true,
    greavard = true, houndstone = true
  
  } },
  ['rainbow_peak'] = { Id = 21, Allowed = {
 ho_oh = true 
  } },
  ['mist_rise_forest'] = { Id = 22, Allowed = {

    caterpie = true, metapod = true, butterfree = true,
    weedle = true, kakuna = true, beedrill = true, 
    ledyba = true, ledian = true, 
    yanma = true, yanmega = true,
    wurmple = true, silcoon = true, beautifly = true,
    cascoon = true, dustox = true,
    combee = true, vespiquen = true,
    scatterbug = true, spewpa = true, vivillon = true,
    grubbin = true, charjabug = true, vikavolt = true,
    cutiefly = true, ribombee = true,
    blipbug = true, dottler = true, orbeetle = true
  
  } },
  ['flyaway_forest'] = { Id = 23, Allowed = {

    pidgey = true, pidgeotto = true, pidgeot = true,
    togepi = true, togetic = true, togekiss = true, 
    hoothoot = true, noctowl = true, 
    natu = true, xatu = true,
    murkrow = true, honchkrow = true, 
    swablu = true, altaria = true,
    starly = true, staravia = true, staraptor = true,
    drifloon = true, drifblim = true,
    chatot = true,
    pidove = true, tranquill = true, unfezant = true,
    fletchling = true, fletchinder = true, talonflame = true,
    rowlet = true, dartrix = true, decidueye = {min_form = 0, max_form = 0},
    pikipek = true, trumbeak = true, toucannon = true,
    celesteela = true,
    squawkabilly = true,
    bombirdier = true
  
  } },
  ['overgrown_forest'] = { Id = 24, Allowed = {

    scyther = true, scizor = true, kleavor = true,
    pinsir = true, 
    bonsly = true, sudowoodo = true, 
    kecleon = true,
    heracross = true, 
    treecko = true, grovyle = true, sceptile = true,
    turtwig = true, grotle = true, torterra = true,
    snivy = true, servine = true, serperior = true,
    sewaddle = true, swadloon = true, leavanny = true,
    venipede = true, whirlipede = true, scolipede = true,
    virizion = true,
    fomantis = true, lurantis = true,
    zarude = true,
    kartana = true,
    cyclizar = true
  
  } },
  ['vibrant_forest'] = { Id = 25, Allowed = {

    pichu = true, pikachu = true, raichu = true,
    meowth = true, persian = true, berrserker = true,
    munchlax = true, snorlax = true,
    aipom = true, ambipom = true, 
    stantler = true, wyrdeer = true,
    mankey = true, primeape = true, annihilape = true,
    slakoth = true, vigoroth = true, slaking = true,
    skitty = true, delcatty = true, 
    glameow = true, purugly = true,
    pansage = true, simisage = true,
    pansear = true, simisear = true,
    panpour = true, simipour = true,
    deerling = true, sawsbuck = true,
    oranguru = true,
    passimian = true,
    grookey = true, thwackey = true, rillaboom = true,
    
  
  } },
  ['rub_a_dub_river'] = { Id = 26, Allowed = {

    goldeen = true, seaking = true,
    totodile = true, croconaw = true, feraligatr = true,
    volbeat = true, 
    illumise = true,
    bidoof = true, bibarel = true,
    buizel = true, floatzel = true,
    keldeo = true,
    cramorant = true,
    dondozo = true,
    tatsugiri = true
  
  } },
  ['tadpole_pond'] = { Id = 27, Allowed = {

    poliwag = true, poliwhirl = true, poliwrath = true, politoed = true,
    lotad = true, lombre = true, ludicolo = true,
    surskit = true, masquerain = true,
    tympole = true, palpitoad = true, seismitoad = true,
    froakie = true, frogadier = true, greninja = true,
    dewpider = true, araquanid = true,
    sobble = true, drizzile = true, inteleon = true,
    tadbulb = true, bellibolt = true
  
  } },
  ['waterfall_lake'] = { Id = 28, Allowed = {

    magikarp = true, gyarados = true,
    feebas = true, milotic = true,
    basculin = true, basculegion = true,
    tynamo = true, eelektrik = true, eelektross = true,
    arrokuda = true, barraskewda = true
  
  } },
  ['furnace_desert'] = { Id = 29, Allowed = {

    sandshrew = {min_form = 0, max_form = 0}, sandslash = {min_form = 0, max_form = 0},
    trapinch = true, vibrava = true, flygon = true,
    cacnea = true, cacturne = true,
    hippopotas = true, hippowdon = true,
    skorupi = true, drapion = true,
    sandile = true, krokorok = true, krookodile = true,
    maractus = true,
    helioptile = true, heliolisk = true,
    minior = true,
    hoopa = true,
    silicobra = true, sandaconda = true,
    flittle = true, espathra = true,
    pheromosa = true
  
  } },
  ['ravaged_field'] = { Id = 30, Allowed = {

    spearow = true, fearow = true, 
    skarmory = true,
    houndour = true, houndoom = true,
    dwebble = true, crustle = true,
    scraggy = true, scrafty = true,
    pawniard = true, bisharp = true, kingambit = true,
    rufflet = true, braviary = {min_form = 0, max_form = 0},
    vullaby = true, mandibuzz = true,
    rockruff = true, lycanroc = true,
    rookidee = true, corvisquire = true, corviknight = true,
    stonjourner = true,
    bramblin = true, brambleghast = true,
    tinkatink = true, tinkatuff = true, tinkaton = true,
    ting_lu = true
  
  } },
  ['magnetic_quarry'] = { Id = 31, Allowed = {

    beldum = true, metang = true, metagross = true,
    bronzor = true, bronzong = true,
    klink = true, klang = true, klinklang = true,
    klefki = true,
    meltan = true, melmetal = true,
    cufant = true, copperajah = true,
    stakataka = true
  
  } },
  ['thunder_meadow'] = { Id = 32, Allowed = {

    sentret = true, furret = true, 
    mareep = true, flaaffy = true, ampharos = true,
    electrike = true, manectric = true,
    plusle = true,
    minun = true,
    castform = true,
    chingling = true, chimecho = true,
    shinx = true, luxio = true, luxray = true,
    pachirisu = true,
    emolga = true,
    dedenne = true,
    oricorio = {min_form = 1, max_form = 1},
    togedemaru = true,
    xurkitree = true,
    zeraora = true,
    yamper = true, boltund = true,
    morpeko = true,
    pawmi = true, pawmo = true, pawmot = true,
    wattrel = true, kilowattrel = true
  
  } },
  ['jungle'] = { Id = 33, Allowed = {

    oddish = true, gloom = true, vileplume = true, bellossom = true,
    bellsprout = true, weepinbell = true, victreebel = true,
    voltorb = {min_form = 1, max_form = 1}, electrode = {min_form = 1, max_form = 1}, 
    exeggcute = true, exeggutor = true,
    tangela = true, tangrowth = true,
    sunkern = true, sunflora = true, 
    tropius = true,
    carnivine = true,
    applin = true, flapple = true, appletun = true,
    smoliv = true, dolliv = true, arboliva = true,
    capsakid = true, scovillain = true,
    buzzwole = true
  
  } },
  ['safari'] = { Id = 34, Allowed = {

    nidoran_f = true, nidorina = true, nidoqueen = true,
    nidoran_m = true, nidorino = true, nidoking = true,
    doduo = true, dodrio = true,
    rhyhorn = true, rhydon = true, rhyperior = true, 
    kangaskhan = true,  
    tauros = true,
    phanpy = true, donphan = true,
    miltank = true,
    blitzle = true, zebstrika = true,
    bouffalant = true,
    litleo = true, pyroar = true
  
  } },
  ['wild_plains'] = { Id = 35, Allowed = {

    rattata = true, raticate = true, 
    ekans = true, arbok = true, 
    farfetchd = true, sirfetchd = true,
    drowzee = true, hypno = true,
    poochyena = true, mightyena = true, 
    zigzagoon = true, linoone = true, obstagoon = true,
    zangoose = true,
    seviper = true, 
    stunky = true, skuntank = true,
    patrat = true, watchog = true,
    yungoos = true, gumshoos = true,
    skwovet = true, greedent = true
  
  } },
  ['ancient_relic'] = { Id = 36, Allowed = {

    aerodactyl = true,
    baltoy = true, claydol = true,
    regirock = true, regice = true, registeel = true, regigigas = true,
    sigilyph = true,
    golett = true, golurk = true,
    honedge = true, doublade = true, aegislash = true,
    regieleki = true, regidrago = true,
    charcadet = true, armarouge = true, ceruledge = true,
    gimmighoul = true, gholdengo = true
  
  } },
  ['aged_chamber_an'] = { Id = 37, Allowed = {

    unown = { min_form = 0, max_form = 13 },
    yamask = { min_form = 0, max_form = 0 }, cofagrigus = true
  
  } },
  ['aged_chamber_o'] = { Id = 38, Allowed = {

    unown = { min_form = 14, max_form = 25 },
    yamask = { min_form = 1, max_form = 1 },    
    runerigus = true    
  
  } },
  ['treasure_sea'] = { Id = 39, Allowed = {

    horsea = true, seadra = true, kingdra = true, 
    remoraid = true, octillery = true,
    carvanha = true, sharpedo = true, 
    anorith = true, armaldo = true, 
    luvdisc = true,
    skrelp = true, dragalge = true,
    clauncher = true, clawitzer = true,
    wimpod = true, golisopod = true,
    dhelmise = true,
    veluza = true
  
  } },
  ['deep_sea_floor'] = { Id = 40, Allowed = {

    omanyte = true, omastar = true,
    kabuto = true, kabutops = true,
    chinchou = true, lanturn = true, 
    lileep = true, cradily = true, 
    clamperl = true, huntail = true, gorebyss = true, 
    relicanth = true,
    finneon = true, lumineon = true,
    phione = true,
    manaphy = true,
    frillish = true, jellicent = true,
    nihilego = true
  
  } },
  ['seafloor_cave'] = { Id = 41, Allowed = {

    kyogre = true
  
  } },
  ['scorched_plains'] = { Id = 42, Allowed = {

    growlithe = true, arcanine = true,
    ponyta = {min_form = 0, max_form = 0}, rapidash = {min_form = 0, max_form = 0}, 
    marowak = {min_form = 1, max_form = 1},
    cyndaquil = true, quilava = true, typhlosion = {min_form = 0, max_form = 0}, 
    torchic = true, combusken = true, blaziken = true, 
    chimchar = true, monferno = true, infernape = true,
    tepig = true, pignite = true, emboar = true,
    darumaka = {min_form = 0, max_form = 0}, darmanitan = {min_form = 0, max_form = 0},
    fennekin = true, braixen = true, delphox = true,
    litten = true, torracat = true, incineroar = true,
    oricorio = {min_form = 0, max_form = 0},
    salandit = true, salazzle = true,
    blacephalon = true,
    scorbunny = true, raboot = true, cinderace = true,
    sizzlipede = true, centiskorch = true,
    fuecoco = true, crocalor = true, skeledirge = true,
    chi_yu = true
  
  } },
  ['crater'] = { Id = 43, Allowed = {

    magby = true, magmar = true, magmortar = true, 
    slugma = true, magcargo = true, 
    numel = true, camerupt = true, 
    torkoal = true,
    heatran = true,
    heatmor = true,
    larvesta = true, volcarona = true,
    volcanion = true,
    turtonator = true,
    rolycoly = true, carkol = true, coalossal = true
  
  } },
  ['volcanic_pit'] = { Id = 44, Allowed = {

    groudon = true

  
  } },
  ['mushroom_forest'] = { Id = 45, Allowed = {

    paras = true, parasect= true,
    seedot = true, nuzleaf = true, shiftry = true, 
    shroomish = true, breloom = true,
    foongus = true, amoonguss = true,
    chespin = true, quilladin = true, chesnaught = true,
    morelull = true, shiinotic = true,
    bounsweet = true, steenee = true, tsareena = true,
    toedscool = true, toedscruel = true,
    wo_chien = true
  
  } },
  ['healing_forest'] = { Id = 46, Allowed = {

    celebi = true
  
  } },
  ['transform_forest'] = { Id = 47, Allowed = {

    eevee = true, 
    vaporeon = true,
    jolteon = true, 
    flareon = true, 
    espeon = true, 
    umbreon = true, 
    leafeon = true,
    glaceon = true, 
    sylveon = true
  
  } },
  ['secretive_forest'] = { Id = 48, Allowed = {

    venonat = true, venomoth = true,
    spinarak = true, ariados = true,
    pineco = true, forretress = true,
    nincada = true, ninjask = true, shedinja = true,
    kricketot = true, kricketune = true,
    burmy = true, wormadam = true, mothim = true,
    karrablast = true, escavalier = true,
    joltik = true, galvantula = true,
    shelmet = true, accelgor = true,
    tarountula = true, spidops = true,
    nymble = true, lokix = true,
    rellor = true, rabsca = true
  
  } },
  ['turtleshell_pond'] = { Id = 49, Allowed = {

    squirtle = true, wartortle = true, blastoise = true, 
    psyduck = true, golduck = true,
    azurill = true, marill = true, azumarill = true,
    corphish = true, crawdaunt = true,
    tirtouga = true, carracosta = true,
    ducklett = true, swanna = true,
    chewtle = true, drednaw = true,
    quaxly = true, quaxwell = true, quaquaval = true,
    flamigo = true
  
  } },
  ['legendary_island'] = { Id = 50, Allowed = {

    articuno = true, 
    zapdos = true, 
    moltres = true
  
  } },
  ['bountiful_sea'] = { Id = 51, Allowed = {

    tentacool = true, tentacruel = true, 
    slowpoke = true, slowbro = true, slowking = true,
    shellder = true, cloyster = true,
    staryu = true, starmie = true,
    inkay = true, malamar = true,
    bruxish = true,
    pincurchin = true,
    dracovish = true
  
  } },
  ['serene_sea'] = { Id = 52, Allowed = {

    qwilfish = true, overqwil = true, 
    mantyke	 = true, mantine = true,
    wailmer = true, wailord = true,
    alomomola = true,
    wishiwashi = true,
    arctovish = true,
    finizen = true, palafin = true
  
  } },
  ['deep_sea_current'] = { Id = 53, Allowed = {

    lugia = true
  
  } },
  ['shallow_beach'] = { Id = 54, Allowed = {

    krabby = true, kingler = true, 
    corsola = true, cursola = true,
    wingull = true, pelipper = true,
    shellos = true, gastrodon = true,
    oshawott = true, dewott = true, samurott = true,
    binacle = true, barbaracle = true,
    popplio = true, bionne = true, primarina = true,
    oricorio = {min_form = 2, max_form = 2},
    mareanie = true, toxapex = true,
    sandygast = true, palossand = true,
    pyukumuku = true,
    olobbopus = true, grapploct = true,
    wiglett = true, wugtrio = true,
  
  } },
  ['ice_floe_beach'] = { Id = 55, Allowed = {

    seel = true, dewgong = true, 
    spheal = true, sealeo = true, walrein = true,
    piplup = true, prinplup = true, empoleon = true,
    cubchoo = true, beartic = true,
    cryogonal = true,
    bergmite = true, avalugg = true,
    eiscue = true,
    arctozolt = true,
    cetoddle = true, cetitan = true
  
  } },
  ['stratos_lookout'] = { Id = 56, Allowed = {

    rayquaza = true
    
  } },
  ['final_island'] = { Id = 57, Allowed = {

    mew = true
    
  } },
  ['enclosed_island'] = { Id = 58, Allowed = {

    deoxys = true
    
  } },
  ['southern_island'] = { Id = 59, Allowed = {

    latias = true,
    latios = true
  
  } },
}
-- END GENERATED FRIEND AREA REGISTRY

local function by_id()
  local result = {}
  for name, area in pairs(FriendAreas.AREAS) do
    area.Name = name
    result[area.Id] = area
  end
  return result
end

function FriendAreas.Allowed(name)
  local area = FriendAreas.AREAS[name]
  assert(area ~= nil, 'unknown friend area ' .. tostring(name))
  return area.Allowed
end

local function is_allowed(allowed, character)
  local species = string.lower(tostring(character.BaseForm.Species))
  local rule = allowed[species]
  if rule == true then return true end
  if type(rule) == 'table' then
    local form = tonumber(character.BaseForm.Form) or 0
    return form >= rule.min_form and form <= rule.max_form
  end
  return false
end

function FriendAreas.Residents(name)
  local allowed = FriendAreas.Allowed(name)
  local result = {}
  local team = _DATA.Save.ActiveTeam
  -- The leader is already represented by CH('PLAYER'); every other matching
  -- active member and every matching reserve member can appear as a resident.
  for index = 0, team.Players.Count - 1 do
    local character = team.Players[index]
    if index ~= team.LeaderIndex and is_allowed(allowed, character) then
      result[#result + 1] = character
    end
  end
  for index = 0, team.Assembly.Count - 1 do
    local character = team.Assembly[index]
    if is_allowed(allowed, character) then result[#result + 1] = character end
  end
  return result
end

function FriendAreas.IsInhabited(name)
  local allowed = FriendAreas.Allowed(name)
  for _, character in ipairs(Team.GetRosterCharacters()) do
    if is_allowed(allowed, character) then return true end
  end
  return false
end

local function destination(id, entry)
  return { Flag = true, Zone = 'eota_friend_area', ID = id, Entry = entry or 0 }
end

function FriendAreas.OpenInhabitedMenu()
  local choices = {}
  local indexed = by_id()
  for id = 3, 59 do
    local area = indexed[id]
    if area ~= nil and FriendAreas.IsInhabited(area.Name) then
      choices[#choices + 1] = destination(id, 0)
    end
  end
  if #choices == 0 then
    UI:WaitShowDialogue(STRINGS:FormatKey('EOTA_FRIEND_AREA_EMPTY'))
    return false
  end
  COMMON.ShowDestinationMenu({}, choices)
  return true
end

function FriendAreas.ShowDestinationMenu(ground_entrances)
  local indexed = by_id()
  local choices = {}
  for index = 1, #ground_entrances do
    local target = ground_entrances[index]
    local id = tonumber(target.ID)
    local area = indexed[id]
    if id == 2 or (area ~= nil and FriendAreas.IsInhabited(area.Name)) then
      local zone = _DATA.DataIndices[RogueEssence.Data.DataManager.DataType.Zone]:Get(
        'eota_friend_area')
      local ground = _DATA:GetGround(zone.Grounds[id])
      choices[#choices + 1] = {
        Name = ground:GetColoredName(), Id = id, Entry = tonumber(target.Entry) or 0,
        Dest = RogueEssence.Dungeon.ZoneLoc('eota_friend_area', -1, id,
          tonumber(target.Entry) or 0)
      }
    end
  end
  if #choices == 0 then
    UI:WaitShowDialogue(STRINGS:FormatKey('EOTA_FRIEND_AREA_NO_NEIGHBORS'))
    return false
  end
  SOUND:PlaySE('Menu/Skip')
  UI:DestinationMenu(choices, 1)
  UI:WaitForChoice()
  local selected = UI:ChoiceResult()
  if selected == nil then return false end
  local target = choices[selected]
  SOUND:PlayBGM('', true)
  GAME:FadeOut(false, 20)
  if target.Id == 2 then
    -- EnterZone can tear down the active Friend Area zone while it is still
    -- resolving this callback.  Returning to the atlas as a ground-map switch
    -- avoids that same-zone crash and preserves the original return marker.
    GAME:EnterGroundMap('friend_area_map', 'Enter_' .. tostring(target.Entry), true)
  else
    GAME:EnterZone('eota_friend_area', -1, target.Id, target.Entry)
  end
  return true
end

local function locate(target)
  local team = _DATA.Save.ActiveTeam
  local active = team.Players:IndexOf(target.Data)
  if active >= 0 then return false, active end
  local reserve = team.Assembly:IndexOf(target.Data)
  assert(reserve >= 0, 'friend area resident is not in the roster')
  return true, reserve
end

local function save_resident_change()
  GROUND:RefreshPlayer()
  GAME:GroundSave()
end

function FriendAreas.ShowResident(target)
  GROUND:CharTurnToChar(target, CH('PLAYER'))
  UI:SetSpeaker(target)
  UI:WaitShowDialogue(STRINGS:FormatKey('EOTA_FRIEND_AREA_GREETING'))
  while true do
    local assembly, index = locate(target)
    local team = _DATA.Save.ActiveTeam
    local can_change = assembly and team.Players.Count < Team.MAX_ACTIVE or
      (not assembly and team.Players.Count > 1 and index ~= team.LeaderIndex)
    local join_label = assembly and 'EOTA_FRIEND_AREA_JOIN' or
      'EOTA_FRIEND_AREA_STANDBY'
    local favorite_label = target.Data.IsFavorite and
      'MENU_FAVORITE_OFF' or 'MENU_FAVORITE'
    UI:BeginChoiceMenu(STRINGS:FormatKey('EOTA_FRIEND_AREA_PROMPT'), {
      { STRINGS:FormatKey('MENU_TEAM_SUMMARY'), true },
      { STRINGS:FormatKey(join_label), can_change },
      { STRINGS:FormatKey('MENU_ASSEMBLY_RENAME'), not target.Data.NameLocked },
      { STRINGS:FormatKey(favorite_label), true },
      { STRINGS:FormatKey('MENU_EXIT'), true }
    }, 1, 5)
    UI:WaitForChoice()
    local choice = UI:ChoiceResult()
    if choice == 1 then
      local menu = RogueEssence.Menu.MemberFeaturesMenu(
        team, index, assembly, team.Assembly.Count > 0, false)
      UI:SetCustomMenu(menu)
      UI:WaitForChoice()
    elseif choice == 2 and can_change then
      if assembly then
        RogueEssence.Ground.GroundScene.Instance:SilentAddToTeam(index)
      else
        -- Native transition returns held items safely and maintains leader state.
        RogueEssence.Ground.GroundScene.Instance:SilentSendHome(index)
      end
      save_resident_change()
      return true
    elseif choice == 3 and not target.Data.NameLocked then
      UI:NameMenu(STRINGS:FormatKey('INPUT_NAME_TITLE'), '', 120,
        target.Data.Nickname)
      UI:WaitForChoice()
      local name = UI:ChoiceResult()
      if name ~= nil then
        GAME:SetCharacterNickname(target.Data, name)
        save_resident_change()
      end
    elseif choice == 4 then
      target.Data.IsFavorite = not target.Data.IsFavorite
      save_resident_change()
    elseif choice == 5 or choice == nil then
      return false
    end
  end
end

return FriendAreas
