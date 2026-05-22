/**
 * Created by austin.turner on 2019-05-13.
 */

({
    /**
     *
     * @param component
     * @param values [*optional]
     */
    /*
    copyValuesToPrevValues: function(component, values) {
        var previousValues = values.map(function(value) {return value;});
        component.set('v.previousValues', previousValues);
    },
*/
    /**
     * Returns true if list contains "all"
     * @param component
     * @param values
     * @returns {boolean}
     */
    /*
    containsAll: function(values) {
        var helper = this;
        return values.includes('');
    },
*/
    /**
     * If new values list contains "All" but previousValue list does not, this returns true, else false
     * @param component
     * @param values
     * @returns {boolean}
     */
    /*
    allWasJustAdded: function(component, values) {
        var helper = this;
        var previousValues = component.get('v.previousValues');
        var hasAll = values.includes('');
        if(hasAll) {
            if(previousValues.length === 0 && values.length > 1) {
                // the first time this runs, the previous value is not initialized, so we make sure the first movement works
                return false;
            }
            return !previousValues.includes('');
        } else {
            return false;
        }
    },

    notAllPredicateFn: function(value) {
        return value !== '';
    },
    */
});