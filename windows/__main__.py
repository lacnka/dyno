import sys

if "--install-update" in sys.argv:
    from dynowin.updater import install
    sys.exit(install(sys.argv))

from dynowin.app import main  # noqa: E402

sys.exit(main())
