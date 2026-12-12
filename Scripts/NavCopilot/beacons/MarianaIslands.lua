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
		display_name = _('MTMACAJNA');
		beaconId = 'world_0';
		type = BEACON_TYPE_HOMER;
		callsign = 'AJA';
		frequency = 385000.000000;
		position = { -3436.749756, 192.952586, -6602.758789 };
		direction = -25.464790;
		positionGeo = { latitude = 13.453405, longitude = 144.736872 };
		sceneObjects = {'t:3481756'};
	};
	{
		display_name = _('Nimitz');
		beaconId = 'world_1';
		type = BEACON_TYPE_VORTAC;
		callsign = 'UNZ';
		frequency = 115800000.000000;
		channel = 105;
		position = { -3308.613770, 194.660687, -6986.220215 };
		direction = 24.955490;
		positionGeo = { latitude = 13.454531, longitude = 144.733321 };
		sceneObjects = {'t:15339063'};
	};
	{
		display_name = _('Saipan');
		beaconId = 'world_2';
		type = BEACON_TYPE_HOMER;
		callsign = 'SN';
		frequency = 312000.000000;
		position = { 179201.037530, 34.008945, 99842.086026 };
		direction = 52.966778;
		positionGeo = { latitude = 15.111283, longitude = 145.710437 };
		sceneObjects = {'t:8937693'};
	};
	{
		display_name = _('Andersen');
		beaconId = 'airfield6_0';
		type = BEACON_TYPE_TACAN;
		callsign = 'UAM';
		channel = 54;
		position = { 11615.371094, 179.119533, 16240.750977 };
		direction = 86.750069;
		positionGeo = { latitude = 13.591233, longitude = 144.946600 };
		sceneObjects = {'t:13015789'};
	};
	{
		display_name = _('Andersen');
		beaconId = 'airfield6_1';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IPMY';
		frequency = 110150000.000000;
		position = { 11230.984375, 175.447472, 15875.927734 };
		direction = 66.208465;
		positionGeo = { latitude = 13.587732, longitude = 144.943259 };
		sceneObjects = {'t:15810875'};
	};
	{
		display_name = _('Andersen');
		beaconId = 'airfield6_2';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IUAM';
		frequency = 110100000.000000;
		position = { 10130.343750, 164.743298, 13251.070313 };
		direction = -113.500825;
		positionGeo = { latitude = 13.577585, longitude = 144.919098 };
		sceneObjects = {'t:15746244'};
	};
	{
		display_name = _('Andersen');
		beaconId = 'airfield6_3';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IYIG';
		frequency = 109350000.000000;
		position = { 11521.810547, 174.113577, 15579.264648 };
		direction = 66.208465;
		positionGeo = { latitude = 13.590338, longitude = 144.940496 };
		sceneObjects = {'t:15810876'};
	};
	{
		display_name = _('Andersen');
		beaconId = 'airfield6_4';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IAND';
		frequency = 109300000.000000;
		position = { 10474.082031, 162.268198, 13216.631836 };
		direction = -114.010146;
		positionGeo = { latitude = 13.580689, longitude = 144.918753 };
		sceneObjects = {'t:15803227'};
	};
	{
		display_name = _('Andersen');
		beaconId = 'airfield6_5';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IUAM';
		frequency = 110100000.000000;
		position = { 11405.985352, 179.662503, 16448.888672 };
		direction = -113.620825;
		positionGeo = { latitude = 13.589357, longitude = 144.948539 };
		sceneObjects = {'t:52535296'};
		chartOffsetX = 4109.000000;
	};
	{
		display_name = _('Andersen');
		beaconId = 'airfield6_6';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IAND';
		frequency = 109300000.000000;
		position = { 11862.963303, 179.999860, 16134.421092 };
		direction = -113.630831;
		positionGeo = { latitude = 13.593463, longitude = 144.945598 };
		sceneObjects = {'t:52535297'};
		chartOffsetX = 3872.000000;
	};
	{
		display_name = _('Andersen');
		beaconId = 'airfield6_7';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IYIG';
		frequency = 109350000.000000;
		position = { 10254.586245, 161.391977, 12456.810317 };
		direction = 66.348484;
		positionGeo = { latitude = 13.578646, longitude = 144.911752 };
		sceneObjects = {'t:52535298'};
		chartOffsetX = 3987.000000;
	};
	{
		display_name = _('Andersen');
		beaconId = 'airfield6_8';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IPMY';
		frequency = 110150000.000000;
		position = { 9716.791016, 168.998231, 12586.375977 };
		direction = 66.373456;
		positionGeo = { latitude = 13.573797, longitude = 144.912991 };
		sceneObjects = {'t:52535299'};
		chartOffsetX = 4138.000000;
	};
	{
		display_name = _('AntonioBWonPat');
		beaconId = 'airfield4_0';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IAWD';
		frequency = 110900000.000000;
		position = { 872.144714, 94.243914, 1873.931763 };
		direction = -114.591552;
		positionGeo = { latitude = 13.493032, longitude = 144.814772 };
		sceneObjects = {'t:52527104'};
		chartOffsetX = 4105.000000;
	};
	{
		display_name = _('AntonioBWonPat');
		beaconId = 'airfield4_1';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IAWD';
		frequency = 110900000.000000;
		position = { -366.423035, 77.792078, -1274.609497 };
		direction = -114.082259;
		positionGeo = { latitude = 13.481585, longitude = 144.785804 };
		sceneObjects = {'t:15453000'};
	};
	{
		display_name = _('AntonioBWonPat');
		beaconId = 'airfield4_2';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IGUM';
		frequency = 110300000.000000;
		position = { 548.931290, 79.176356, 1684.219787 };
		direction = -114.591552;
		positionGeo = { latitude = 13.490096, longitude = 144.813047 };
		sceneObjects = {'t:52527105'};
		chartOffsetX = 3501.000000;
	};
	{
		display_name = _('AntonioBWonPat');
		beaconId = 'airfield4_3';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'IGUM';
		frequency = 110300000.000000;
		position = { -631.026611, 77.792078, -1149.327148 };
		direction = -114.591552;
		positionGeo = { latitude = 13.479205, longitude = 144.786982 };
		sceneObjects = {'t:15453315'};
	};
	{
		display_name = _('Rota');
		beaconId = 'airfield1_0';
		type = BEACON_TYPE_HOMER;
		callsign = 'GRO';
		frequency = 332000.000000;
		position = { 75584.387208, 173.311117, 48455.189908 };
		direction = 93.710430;
		positionGeo = { latitude = 14.171648, longitude = 145.239866 };
		sceneObjects = {'t:278550'};
	};
	{
		display_name = _('Saipan');
		beaconId = 'airfield2_0';
		type = BEACON_TYPE_ILS_LOCALIZER;
		callsign = 'IGSN';
		frequency = 109900000.000000;
		position = { 180641.455182, 64.190265, 103385.992131 };
		direction = -111.803190;
		positionGeo = { latitude = 15.124488, longitude = 145.743333 };
		sceneObjects = {'t:52510721'};
		chartOffsetX = 3013.000000;
	};
	{
		display_name = _('Saipan');
		beaconId = 'airfield2_1';
		type = BEACON_TYPE_ILS_GLIDESLOPE;
		callsign = 'PGSN';
		frequency = 109900000.000000;
		position = { 179748.296875, 65.000065, 100905.421875 };
		direction = -113.840375;
		positionGeo = { latitude = 15.116286, longitude = 145.720300 };
		sceneObjects = {'t:52510720'};
		chartOffsetX = 3013.000000;
	};
}
