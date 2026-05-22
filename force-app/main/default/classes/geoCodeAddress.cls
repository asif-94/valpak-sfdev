public with sharing class geoCodeAddress {

    // =========================================================
    // CONFIG
    // =========================================================
    // Create Named Credential:
    // Name: Valpak_API
    // URL : https://apidev.valpak.com
    
    private static final String GEOCODE_ENDPOINT =
            'callout:Valpak_API/ent/listdata/v1/AddressStandardizationAPI/GeocodeAddress';        
    private static final String REVERSE_ENDPOINT =
            'callout:Valpak_API/ent/listdata/v1/AddressStandardizationAPI/ReverseGeocodeAddress';

    // =========================================================
    // REQUEST WRAPPERS
    // =========================================================
    public class GeocodeRequest {
        public List<AddressRequest> addresses;

        public GeocodeRequest() {
            addresses = new List<AddressRequest>();
        }
    }

    public class AddressRequest {
        public String Address;
        public String City;
        public String Region;
        public String Postal;
        public String Country;
    }

    public class ReverseGeocodeRequest {
        public List<GeoLocation> locations;
        public ReverseGeocodeRequest() { locations = new List<GeoLocation>(); }
    }

    // =========================================================
    // RESPONSE WRAPPERS
    // =========================================================
    public class GeocodeResponse {
        public SpatialReference spatialReference;
        public List<LocationResult> locations;
    }

    public class SpatialReference {
        public Integer wkid;
        public Integer latestWkid;
    }

    public class LocationResult {
        public String address;
        public GeoLocation location;
        public Decimal score;
        public LocationAttributes attributes;
    }

    public class GeoLocation {
        public Decimal x; // longitude
        public Decimal y; // latitude
    }

    public class LocationAttributes {
        public Integer ResultID;
        public Integer OBJECTID;
        public Decimal Score;
        public String Match_addr;
        public String Addr_type;
        public String StAddr;
        public String City;
        public String Region;
        public String Postal;
        public String Country;
    }

    // =========================================================
    // MAIN CALLOUT METHOD
    // =========================================================
    public static GeocodeResponse geocode(List<AddressRequest> addressList) {
        if (addressList == null || addressList.isEmpty()) {
            return null;
        }

        GeocodeRequest wrapper = new GeocodeRequest();
        wrapper.addresses = addressList;

        HttpRequest req = new HttpRequest();
        req.setEndpoint(GEOCODE_ENDPOINT);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(60000);
        req.setBody(JSON.serialize(wrapper));

        Http http = new Http();
        HttpResponse res = http.send(req);
        System.debug('GeocodeAddress response: ' + res.getBody());
        system.debug('res.getStatusCode:' + res.getStatusCode());

        if (res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
            return (GeocodeResponse) JSON.deserialize(res.getBody(), GeocodeResponse.class);
        }

        throw new CalloutException(
            'GeocodeAddress failed. Status=' + res.getStatusCode() +
            ', Body=' + res.getBody()
        );
    }

    // =========================================================
    // CONVENIENCE METHOD (single address)
    // =========================================================
    
    public static GeocodeResponse geocodeSingle(
        String street,
        String city,
        String region,
        String postal,
        String country
    ) {
        AddressRequest a = new AddressRequest();
        a.Address = street;
        a.City = city;
        a.Region = region;
        a.Postal = postal;
        a.Country = country;

        return geocode(new List<AddressRequest>{ a });
    }

    public class FirstGeocodeResult {
    public String street;
    public String city;
    public String region;
    public String postalCode;
    public String country;
    public Decimal longitude; // x
    public Decimal latitude;  // y
}

public static FirstGeocodeResult getFirstLocationDetails(GeocodeResponse resp) {

    if (resp == null || resp.locations == null || resp.locations.isEmpty()) {
        return null;
    }

    LocationResult first = resp.locations[0];
    if (first == null) {
        return null;
    }

    FirstGeocodeResult out = new FirstGeocodeResult();

    // Coordinates
    if (first.location != null) {
        out.longitude = first.location.x; // x = longitude
        out.latitude  = first.location.y; // y = latitude
    }

    // Address fields (best source = attributes)
    if (first.attributes != null) {
        out.street     = first.attributes.StAddr;
        out.city       = first.attributes.City;
        out.region     = first.attributes.Region;
        out.postalCode = first.attributes.Postal;
        out.country    = first.attributes.Country;
    }

    return out;
}

// =========================================================
    // REVERSE GEOCODE (Lat/Long -> Address)
    // =========================================================
    public static GeocodeResponse reverseGeocode(List<GeoLocation> locs) {

        if (locs == null || locs.isEmpty()) {
            return null;
        }

        ReverseGeocodeRequest wrapper = new ReverseGeocodeRequest();
        wrapper.locations = locs;

        HttpRequest req = new HttpRequest();
        req.setEndpoint(REVERSE_ENDPOINT);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(60000);
        req.setBody(JSON.serialize(wrapper));

        Http http = new Http();
        HttpResponse res = http.send(req);
        System.debug('ReverseGeocode response: ' + res.getBody());
        system.debug('res.getStatusCode:' + res.getStatusCode());

        if (res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
            return (GeocodeResponse) JSON.deserialize(res.getBody(), GeocodeResponse.class);
        }

        throw new CalloutException(
            'ReverseGeocode failed. Status=' + res.getStatusCode() +
            ', Body=' + res.getBody()
        );

    }

    public static GeocodeResponse reverseGeocodeSingle(Decimal longitudeX, Decimal latitudeY) {

        GeoLocation l = new GeoLocation();
        l.x = longitudeX;
        l.y = latitudeY;

        return reverseGeocode(new List<GeoLocation>{ l });
    }


}