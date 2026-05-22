/**
 * Created by austinturner on 12/4/18.
 */
({

    doInit: function(component, event, helper) {
        if(component.get('v.versions').length > 1) {
            component.set('v.alwaysShow', true);
        }
        var version = helper.getSelectedVersion(component);
        if(version) {
            component.set('v.selectedVersionName', version.name);
        }
    },

    onRadioChange: function(component, event, helper) {
        var key = event.getSource().get("v.name");
        var versions = component.get('v.versions');
        versions.forEach(function(version) {
            version.selected = version.key === key;
            if(version.selected) {
                component.set('v.selectedVersionName', version.name);
            }
        });
        component.set('v.versions', versions);
        component.getEvent('CPQ_EV_NTAChangeVersion').setParams({key: event.getSource().get("v.name")}).fire();
    },

    onAddVersion: function(component, event, helper) {
        component.set('v.alwaysShow', true);
        component.set('v.expanded', true);
        component.getEvent('CPQ_EV_NTAAddRemoveVersion').setParams({action: 'add'}).fire();
    },

    doneRendering: function(component, event, helper) {
        if(component.get('v.alwaysShow') === true){
            console.log('scrolling');
            // Adi K commented to Prevent Error When Exapand Versions and Load Quote w/Versions
           // component.find('VersionsScrollWrapper').scrollTo("bottom",0,0);
        }
    },

    onDeleteVersion: function(component, event, helper) {
        var versions = component.get('v.versions');
        var version = versions.find(function(version) { return version.key === event.getSource().get("v.name"); });
        if(version.localQty === 0 && version.outboundQty === 0) {
            if(versions.length === 1) {
                // This is the only version, we will hide the version but won't actually delete it
                component.set('v.alwaysShow', false);
            } else {
                // delete
                versions = versions.filter(function(v) { return v.key !== version.key; });
                // if selected version is deleted, select some other version
                if(version.selected && versions.length > 0) {
                    versions[0].selected = true;
                    component.set('v.versions', versions);
                    component.getEvent('CPQ_EV_NTAChangeVersion').setParams({key: versions[0].key}).fire();
                } else {
                    component.set('v.versions', versions);
                }
                component.getEvent('CPQ_EV_NTAAddRemoveVersion').setParams({action: 'delete', id: version.record.Id}).fire();
            }
        } else {
            version.status = utils.CONSTANTS.VERSION_STATUS.PENDING_DELETE;
            version.mode = 'view';
            // notify parent that versions changed (e.x. that status changed on a version - used to determine if selection should be disabled)
            component.set('v.versions', versions);
            component.getEvent('CPQ_EV_NTAChangeVersion').fire();
        }
    },

    onUnDeleteVersion: function(component, event, helper) {
        var versions = component.get('v.versions');
        var version = helper.getVersionFromEvent(versions, event);
        version.status = 'Existing';
        component.set('v.versions', versions);
        // notify parent that versions changed (e.x. that status changed on a version - used to determine if selection should be disabled)
         component.getEvent('CPQ_EV_NTAChangeVersion').fire();
    },

    onQuantityChange: function(component, event, helper) {
        var versions = component.get('v.versions');
        // Ensure data is always a number, as HTML input changes to string
        versions.forEach(function(version) {
            if(_.isString(version.bulkQty)) {
                version.bulkQty = Number(version.bulkQty);
            }
            if(_.isString(version.supplementsQty)) {
                version.supplementsQty = Number(version.supplementsQty);
            }
        });
        utils.log('onQuantityChange()', component.get('v.versions'));
        // save back to versions with numerical data
        component.set('v.versions', versions);
        // fire event for parent to recalc quantities
        component.getEvent('CPQ_EV_NTAChangeVersionQty').fire();
    },

    activateEdit: function(component, event, helper) {
        var versions = component.get('v.versions');
        var version = helper.getVersionFromEvent(versions, event);
        version.mode = 'edit';
        component.set('v.versions', versions);
    },

    activateEdit: function(component, event, helper) {
        var versions = component.get('v.versions');
        var version = helper.getVersionFromEvent(versions, event);
        versions.forEach(function(v) { v.mode = 'view'}); // set all versions to view (only one edit mode active at a time)
        version.mode = 'edit';
        component.set('v.versions', versions);
    },

    saveEdit: function(component, event, helper) {
        var versions = component.get('v.versions');
        var version = helper.getVersionFromEvent(versions, event);
        version.mode = 'view';
        component.set('v.versions', versions);
        component.set('v.selectedVersionName', version.name);
    },

    toggleExpand: function(component, event, helper) {
        component.set('v.expanded', !component.get('v.expanded'));
        var version = helper.getSelectedVersion(component);
    },



})