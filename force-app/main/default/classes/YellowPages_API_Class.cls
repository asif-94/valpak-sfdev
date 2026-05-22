public with sharing class YellowPages_API_Class {

public class InputParams {
        public String xsitype;
        public String appId;
        public String dnt;
        public String format;
        public String userIpAddress;
        public String userReferrer;
        public String requestId;
        public Boolean shortUrl;
        public String test;
        public String userAgent;
        public String visitorId;
        public Integer listingCount;
        public Boolean phoneSearch;
        public Integer radius;
        public String searchLocation;
        public String xsort;
        public String term;
        public String termType;
    }

    public class SearchListing {
        public String adImage;
        public String adImageClick;
        public String additionalText;
        public String audioURL;
        public Double averageRating;
        public String baseClickURL;
        public String businessName;
        public String businessNameURL;
        public String categories;
        public String city;
        public Boolean claimed;
        public Boolean claimedStatus;
        public Boolean couponFlag;
        public String couponImageURL;
        public String couponTitle;
        public String couponURL;
        public String customLink;
        public String customLinkText;
        public String description1;
        public String description2;
        public Double distance;
        public String distribAdImage;
        public String distribAdImageClick;
        public String email;
        public Boolean hasDisplayAddress;
        public Boolean hasPriorityShading;
        public Boolean isRedListing;
        public Double latitude;
        public Integer listingId;
        public Double longitude;
        public String moreInfoURL;
        public String noAddressMessage;
        public Boolean omitAddress;
        public Boolean omitPhone;
        public String openHours;
        public String openStatus;
        public String paymentMethods;
        public String phone;
        public String pricePerCall;
        public String primaryCategory;
        public String printAdImage;
        public String printAdImageClick;
        public Integer ratingCount;
        public String ringToNumberDisplay;
        public String searchResultType;
        public String services;
        public String slogan;
        public String state;
        public String street;
        public String videoURL;
        public String viewPhone;
        public String websiteDisplayURL;
        public String websiteURL;
        public Integer zip;
    }

    public class MetaProperties {
        public String didYouMean;
        public String errorCode;
        public Integer listingCount;
        public String message;
        public RelatedCategories relatedCategories;
        public InputParams inputParams;
        public String requestId;
        public String resultCode;
        public String searchCity;
        public Double searchLat;
        public Double searchLon;
        public String searchState;
        public String searchType;
        public Integer searchZip;
        public Integer totalAvailable;
        public String trackingRequestURL;
        public String ypcAttribution;
    }

    public class SearchListings {
        public List<SearchListing> searchListing;
    }

    public SearchResult searchResult;

    public class SearchResult {
        public MetaProperties metaProperties;
        public SearchListings searchListings;
    }

    public class RelatedCategory {
        public Integer count;
        public String name;
    }

    public class RelatedCategories {
        public String xsitype;
        public List<RelatedCategory> relatedCategory;
    }

    
    public static YellowPages_API_Class parse(String json) {
        return (YellowPages_API_Class) System.JSON.deserialize(json, YellowPages_API_Class.class);
    }


}