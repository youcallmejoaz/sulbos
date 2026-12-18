kcmutils_add_qml_kcm(kcm_sulbos_update SOURCES updatesettings.cpp)
target_link_libraries(kcm_sulbos_update PRIVATE
    Qt::Quick
    Qt::DBus
    KF6::CoreAddons
    KF6::KCMUtils
    KF6::I18n
)
