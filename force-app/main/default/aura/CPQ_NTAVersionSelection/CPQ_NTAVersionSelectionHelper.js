/**
 * Created by austinturner on 12/10/18.
 */
({

    getSelectedVersion: function(component) {
        return component.get('v.versions').find(function(version) { return version.selected; });
    },

    getVersionFromEvent: function(versions, event) {
        var eventKey = '';

        try {
            if(!_.isNil(event.getParams().value)) {
                eventKey = event.getParam('value');
            } else {
                eventKey = event.getSource().get("v.name");
            }
        } catch(ex) {
            utils.log('Could not get name from event', ex);
        }
        return versions.find(function(version) { return version.key === eventKey });
    },

})