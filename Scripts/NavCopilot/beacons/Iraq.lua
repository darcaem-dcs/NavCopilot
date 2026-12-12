dofile('Scripts/Database/wsTypes.lua')
dofile('Scripts/World/Radio/BeaconTypes.lua')
dofile('Scripts/World/Radio/BeaconSites.lua')

local disableNauticalBeacons = true

local gettext = require("i_18n")
local       _ = gettext.translate

--WORLD BEACONS

beaconsTableFormat = 2
beacons = {
	{
		display_name = _('RAA');
		beaconId = 'airfield1_0';
		type = BEACON_TYPE_TACAN;
		callsign = 'RAA';
		channel = 80;
		position = { 61461.031250, 173.118993, -164405.296875 };
		direction = -20.371848;
		positionGeo = { latitude = 33.787370, longitude = 42.443594 };
		sceneObjects = {'t:56197987'};
	};
	{
		display_name = _('IRAA');
		beaconId = 'airfield1_1';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IRAA';
		frequency = 108800000.000000;
		position = { 61581.535156, 173.118993, -165048.218750 };
		direction = -89.975619;
		positionGeo = { latitude = 33.788311, longitude = 42.436624 };
		sceneObjects = {'t:167724341'};
		chartOffsetX = 4366.000000;
	};
	{
		display_name = _('ISAD');
		beaconId = 'airfield1_2';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'ISAD';
		frequency = 108900000.000000;
		position = { 61588.195313, 173.118993, -161681.546875 };
		direction = 90.000009;
		positionGeo = { latitude = 33.789121, longitude = 42.472953 };
		sceneObjects = {'t:167739520'};
		chartOffsetX = 4374.000000;
	};
	{
		display_name = _('IRAA');
		beaconId = 'airfield1_3';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IRAA';
		frequency = 108800000.000000;
		position = { 61722.847656, 173.119009, -161062.421875 };
		direction = -90.030014;
		positionGeo = { latitude = 33.790471, longitude = 42.479599 };
		sceneObjects = {'t:56205626'};
		chartOffsetX = 4371.000000;
	};
	{
		display_name = _('ISAD');
		beaconId = 'airfield1_4';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'ISAD';
		frequency = 108900000.000000;
		position = { 61721.785156, 173.118993, -165707.421875 };
		direction = 90.010009;
		positionGeo = { latitude = 33.789427, longitude = 42.429473 };
		sceneObjects = {'t:56197988'};
		chartOffsetX = 4377.000000;
	};
	{
		display_name = _('ALSAHRAAAF');
		beaconId = 'airfield12_0';
		type = BEACON_TYPE_HOMER;
		callsign = 'TKT';
		frequency = 1669000.000000;
		position = { 156934.984375, 128.041067, -61545.042969 };
		direction = -126.899547;
		positionGeo = { latitude = 34.666151, longitude = 43.539306 };
		sceneObjects = {'t:2916408'};
	};
	{
		display_name = _('AlTajiAirport');
		beaconId = 'airfield9_0';
		type = BEACON_TYPE_HOMER;
		callsign = 'TAJI';
		frequency = 1650000.000000;
		position = { 29971.320313, 32.828890, 3254.282471 };
		direction = -19.523006;
		positionGeo = { latitude = 33.527615, longitude = 44.256536 };
		sceneObjects = {'t:13706711'};
	};
	{
		display_name = _('Al Taquddum');
		beaconId = 'airfield13_0';
		type = BEACON_TYPE_TACAN;
		callsign = 'MAT';
		channel = 70;
		position = { 9721.272206, 79.092914, -58556.396585 };
		direction = 31.830989;
		positionGeo = { latitude = 33.339237, longitude = 43.593963 };
		sceneObjects = {'t:48841853'};
	};
	{
		display_name = _('BGD');
		beaconId = 'airfield2_0';
		type = BEACON_TYPE_VOR_DME;
		callsign = 'BGD';
		frequency = 112900000.000000;
		channel = 76;
		position = { 3887.055176, 25.149662, 175.247269 };
		direction = -29.284507;
		positionGeo = { latitude = 33.292159, longitude = 44.225471 };
		sceneObjects = {'t:10867413'};
	};
	{
		display_name = _('');
		beaconId = 'airfield2_1';
		type = BEACON_TYPE_BROADCAST_STATION;
		callsign = 'ORBI';
		frequency = 118700000.000000;
		position = { 1585.714233, 27.766940, -104.605400 };
		direction = 0.000000;
		positionGeo = { latitude = 33.271384, longitude = 44.222650 };
		sceneObjects = {'t:2294063'};
	};
	{
		display_name = _('IYCA');
		beaconId = 'airfield2_2';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IYCA';
		frequency = 110100000.000000;
		position = { -163.384145, 31.486804, 2627.305991 };
		direction = 150.721861;
		positionGeo = { latitude = 33.255789, longitude = 44.252116 };
		sceneObjects = {'t:150249735'};
	};
	{
		display_name = _('IYDB');
		beaconId = 'airfield2_3';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IYDB';
		frequency = 110700000.000000;
		position = { 2722.435130, 29.561021, 979.967294 };
		direction = -30.133337;
		positionGeo = { latitude = 33.281709, longitude = 44.234205 };
		sceneObjects = {'t:150798742'};
	};
	{
		display_name = _('IYCA');
		beaconId = 'airfield2_4';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IYCA';
		frequency = 110100000.000000;
		position = { 3313.937256, 23.823869, 498.205505 };
		direction = 150.438005;
		positionGeo = { latitude = 33.287012, longitude = 44.228985 };
		sceneObjects = {'t:47214269'};
		chartOffsetX = 4530.000000;
	};
	{
		display_name = _('IYDB');
		beaconId = 'airfield2_5';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IYDB';
		frequency = 110700000.000000;
		position = { -872.614075, 33.192996, 2872.959961 };
		direction = -29.559996;
		positionGeo = { latitude = 33.249408, longitude = 44.254808 };
		sceneObjects = {'t:47214270'};
		chartOffsetX = 4527.000000;
	};
	{
		display_name = _('BAP');
		beaconId = 'airfield2_6';
		type = BEACON_TYPE_TACAN;
		callsign = 'BAP';
		frequency = 121700000.000000;
		channel = 64;
		position = { 1052.605835, 28.172674, -109.063896 };
		direction = 58.993438;
		positionGeo = { latitude = 33.266576, longitude = 44.222644 };
		sceneObjects = {'t:47214268'};
	};
	{
		display_name = _('ITAK');
		beaconId = 'airfield2_7';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'ITAK';
		frequency = 110900000.000000;
		position = { 927.357376, 29.563167, -587.468802 };
		direction = -27.277024;
		positionGeo = { latitude = 33.265414, longitude = 44.217518 };
		sceneObjects = {'t:150245742'};
	};
	{
		display_name = _('INHA');
		beaconId = 'airfield2_8';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'INHA';
		frequency = 110300000.000000;
		position = { -1342.820190, 30.265138, 703.772644 };
		direction = 150.000367;
		positionGeo = { latitude = 33.245025, longitude = 44.231560 };
		sceneObjects = {'t:150245743'};
	};
	{
		display_name = _('INHA');
		beaconId = 'airfield2_9';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'INHA';
		frequency = 110300000.000000;
		position = { 1520.132202, 29.731492, -782.421753 };
		direction = 150.459069;
		positionGeo = { latitude = 33.270747, longitude = 44.215377 };
		sceneObjects = {'t:47214271'};
		chartOffsetX = 3639.000000;
	};
	{
		display_name = _('ITAK');
		beaconId = 'airfield2_10';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'ITAK';
		frequency = 110900000.000000;
		position = { -1849.098022, 32.861754, 1121.854736 };
		direction = -29.499102;
		positionGeo = { latitude = 33.240487, longitude = 44.236088 };
		sceneObjects = {'t:47214272'};
		chartOffsetX = 3651.000000;
	};
	{
		display_name = _('BLD');
		beaconId = 'airfield8_0';
		type = BEACON_TYPE_VORTAC;
		callsign = 'BLD';
		frequency = 114600000.000000;
		channel = 93;
		position = { 74670.156250, 44.000044, 14336.176758 };
		direction = 50.080749;
		positionGeo = { latitude = 33.931403, longitude = 44.372948 };
		sceneObjects = {'t:171410905'};
	};
	{
		display_name = _('BaladAirbase');
		beaconId = 'airfield8_1';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IANC';
		frequency = 109950000.000000;
		position = { 74333.437500, 44.000044, 14886.862305 };
		direction = -34.005996;
		positionGeo = { latitude = 33.928397, longitude = 44.378928 };
		sceneObjects = {'t:57419112'};
		chartOffsetX = 4140.000000;
	};
	{
		display_name = _('BaladAirbase');
		beaconId = 'airfield8_2';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IANC';
		frequency = 109950000.000000;
		position = { 77153.343750, 44.000044, 12785.370117 };
		direction = -33.953052;
		positionGeo = { latitude = 33.953711, longitude = 44.356001 };
		sceneObjects = {'t:171967203'};
	};
	{
		display_name = _('BaladAirbase');
		beaconId = 'airfield8_3';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IBLD';
		frequency = 109900000.000000;
		position = { 77801.156250, 44.000044, 12546.711914 };
		direction = 145.999992;
		positionGeo = { latitude = 33.959540, longitude = 44.353374 };
		sceneObjects = {'t:57419113'};
		chartOffsetX = 4143.000000;
	};
	{
		display_name = _('BaladAirbase');
		beaconId = 'airfield8_4';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IBLD';
		frequency = 109900000.000000;
		position = { 74806.534256, 44.000044, 14413.198442 };
		direction = 143.549275;
		positionGeo = { latitude = 33.932637, longitude = 44.373772 };
		sceneObjects = {'t:171410904'};
	};
	{
		display_name = _('ORB');
		beaconId = 'airfield5_0';
		type = BEACON_TYPE_TACAN;
		callsign = 'ORB';
		channel = 47;
		position = { 363032.843750, 625.753189, 13626.941406 };
		direction = 2.970887;
		positionGeo = { latitude = 36.531391, longitude = 44.344691 };
		sceneObjects = {'t:91538069'};
	};
	{
		display_name = _('RER');
		beaconId = 'airfield4_0';
		type = BEACON_TYPE_VOR_DME;
		callsign = 'RER';
		frequency = 116300000.000000;
		channel = 110;
		position = { 331354.906250, 373.681404, -20585.558594 };
		direction = -25.889200;
		positionGeo = { latitude = 36.243138, longitude = 43.966345 };
		sceneObjects = {'t:26380268'};
	};
	{
		display_name = _('ErbilInternationalAirport');
		beaconId = 'airfield4_1';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IREB';
		frequency = 109700000.000000;
		position = { 328753.843750, 373.681404, -22521.990234 };
		direction = 175.804684;
		positionGeo = { latitude = 36.219504, longitude = 43.945112 };
		sceneObjects = {'t:249757867'};
	};
	{
		display_name = _('ErbilInternationalAirport');
		beaconId = 'airfield4_2';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IREA';
		frequency = 109200000.000000;
		position = { 332925.562500, 373.681404, -22446.753906 };
		direction = -1.175618;
		positionGeo = { latitude = 36.257115, longitude = 43.945444 };
		sceneObjects = {'t:251560763'};
	};
	{
		display_name = _('ErbilInternationalAirport');
		beaconId = 'airfield4_3';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IREB';
		frequency = 109700000.000000;
		position = { 333515.406250, 373.681404, -22313.445313 };
		direction = -179.009996;
		positionGeo = { latitude = 36.262445, longitude = 43.946856 };
		sceneObjects = {'t:86812763'};
		chartOffsetX = 5331.000000;
	};
	{
		display_name = _('ErbilInternationalAirport');
		beaconId = 'airfield4_4';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IREA';
		frequency = 109200000.000000;
		position = { 328138.656250, 373.681404, -22406.042969 };
		direction = 0.969996;
		positionGeo = { latitude = 36.213970, longitude = 43.946476 };
		sceneObjects = {'t:86188170'};
		chartOffsetX = 5321.000000;
	};
	{
		display_name = _('ErbilInternationalAirport');
		beaconId = 'airfield4_5';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IRER';
		frequency = 109300000.000000;
		position = { 329250.093750, 373.681404, -20100.587891 };
		direction = -27.680012;
		positionGeo = { latitude = 36.224212, longitude = 43.971990 };
		sceneObjects = {'t:86202655'};
		chartOffsetX = 3159.000000;
	};
	{
		display_name = _('ErbilInternationalAirport');
		beaconId = 'airfield4_6';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IRER';
		frequency = 109300000.000000;
		position = { 331632.656250, 373.681404, -21543.806641 };
		direction = 9.761514;
		positionGeo = { latitude = 36.245549, longitude = 43.955649 };
		sceneObjects = {'t:250659807'};
	};
	{
		display_name = _('KHG');
		beaconId = 'airfield20_0';
		type = BEACON_TYPE_VOR_DME;
		callsign = 'KHG';
		frequency = 113400000.000000;
		channel = 81;
		position = { -431088.303003, 5.000005, 589221.759078 };
		direction = -48.807516;
		positionGeo = { latitude = 29.263887, longitude = 50.316869 };
		sceneObjects = {'t:4425534'};
	};
	{
		display_name = _('KIR');
		beaconId = 'airfield10_0';
		type = BEACON_TYPE_VOR_DME;
		callsign = 'KIR';
		frequency = 111200000.000000;
		channel = 49;
		position = { 245600.578125, 313.000313, 12957.851563 };
		direction = -39.863646;
		positionGeo = { latitude = 35.472658, longitude = 44.346018 };
		sceneObjects = {'t:21366338'};
	};
	{
		display_name = _('KRK');
		beaconId = 'airfield10_1';
		type = BEACON_TYPE_TACAN;
		callsign = 'KRK';
		channel = 86;
		position = { 245445.203125, 313.000313, 13098.612305 };
		direction = 47.395692;
		positionGeo = { latitude = 35.471265, longitude = 44.347581 };
		sceneObjects = {'t:73192616'};
	};
	{
		display_name = _('ISAD');
		beaconId = 'airfield10_2';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'ISAD';
		frequency = 109100000.000000;
		position = { 244318.625000, 313.000313, 13815.641602 };
		direction = 133.551577;
		positionGeo = { latitude = 35.461150, longitude = 44.355565 };
		sceneObjects = {'t:217202864'};
	};
	{
		display_name = _('ISAD');
		beaconId = 'airfield10_3';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'ISAD';
		frequency = 109100000.000000;
		position = { 246465.906250, 313.000313, 11743.508789 };
		direction = 133.651585;
		positionGeo = { latitude = 35.480386, longitude = 44.332570 };
		sceneObjects = {'t:73771232'};
		chartOffsetX = 3226.000000;
	};
	{
		display_name = _('QYW');
		beaconId = 'airfield6_0';
		type = BEACON_TYPE_TACAN;
		callsign = 'QYW';
		channel = 72;
		position = { 280084.299165, 216.786105, -97558.091823 };
		direction = 61.115498;
		positionGeo = { latitude = 35.770671, longitude = 43.121004 };
		sceneObjects = {'t:78323755'};
	};
	{
		display_name = _('');
		beaconId = 'airfield7_0';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'SUL';
		frequency = 111700000.000000;
		position = { 256688.578125, 745.738539, 99231.750000 };
		direction = 132.739984;
		positionGeo = { latitude = 35.574040, longitude = 45.297338 };
		sceneObjects = {'t:75097829'};
		chartOffsetX = 3956.000000;
	};
	{
		display_name = _('');
		beaconId = 'airfield7_1';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'NGA';
		frequency = 111100000.000000;
		position = { 253841.234375, 718.038926, 102311.945313 };
		direction = -47.249998;
		positionGeo = { latitude = 35.548278, longitude = 45.331226 };
		sceneObjects = {'t:74522826'};
		chartOffsetX = 3860.000000;
	};
	{
		display_name = _('');
		beaconId = 'airfield7_2';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'NGA';
		frequency = 111100000.000000;
		position = { 256061.000000, 737.788702, 99762.109375 };
		direction = -47.207497;
		positionGeo = { latitude = 35.568367, longitude = 45.303170 };
		sceneObjects = {'t:222011543'};
	};
	{
		display_name = _('');
		beaconId = 'airfield7_3';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'SUL';
		frequency = 111700000.000000;
		position = { 254258.462951, 726.726801, 101747.591299 };
		direction = 134.016937;
		positionGeo = { latitude = 35.552057, longitude = 45.325014 };
		sceneObjects = {'t:221225292'};
	};
	{
		display_name = _('SUL');
		beaconId = 'airfield7_4';
		type = BEACON_TYPE_VOR_DME;
		callsign = 'SUL';
		frequency = 117000000.000000;
		channel = 117;
		position = { 257300.875000, 747.646072, 98567.929688 };
		direction = -44.563389;
		positionGeo = { latitude = 35.579578, longitude = 45.290032 };
		sceneObjects = {'t:22650889'};
	};
}
