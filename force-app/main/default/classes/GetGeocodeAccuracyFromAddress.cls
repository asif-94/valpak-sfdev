public class GetGeocodeAccuracyFromAddress {
/*
    // Input class for Flow (expects Address Id)
    public class InputWrapper {
        @InvocableVariable(required=true)
        public Id addressId;
    }

    // Output class for Flow (returns GeocodeAccuracy)
    public class OutputWrapper {
        @InvocableVariable
        public String geocodeAccuracy;
    }

    @InvocableMethod(label='Get Geocode Accuracy from Address')
    public static List<OutputWrapper> getAccuracy(List<InputWrapper> inputList) {
        List<OutputWrapper> outputList = new List<OutputWrapper>();

        for (InputWrapper input : inputList) {
            OutputWrapper output = new OutputWrapper();

            // Query 
           Address addresses = [SELECT Id, GeocodeAccuracy FROM Address WHERE  Id = :input.addressId LIMIT 1];
            if (!addresses.isEmpty()) {
                // Retrieve GeocodeAccuracy for the first address record
                output.geocodeAccuracy = addresses[0].GeocodeAccuracy;
            } else {
                output.geocodeAccuracy = null;  // Handle case when no record is found
            }

            outputList.add(output);
        }

        return outputList;
    }
*/
}